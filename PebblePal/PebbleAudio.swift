import Foundation

#if os(iOS)
import AVFoundation

/// Plays Pebble Pal's original, bundled-in-code sounds. No input, files, or networking.
@MainActor final class PebbleAudio {
    enum Cue: Hashable {
        case pet, feed, polish, sleep, talk, walk, music, play, discovery

        fileprivate var notes: [ToneBank.Note] {
            switch self {
            case .pet: [(0.00, 76, 0.18, 0.65), (0.08, 81, 0.21, 0.35)]
            case .feed: [(0.00, 55, 0.12, 0.70), (0.09, 60, 0.12, 0.57)]
            case .polish: [(0.00, 76, 0.22, 0.48), (0.08, 83, 0.24, 0.35), (0.16, 88, 0.27, 0.26)]
            case .sleep: [(0.00, 72, 0.41, 0.44), (0.12, 67, 0.44, 0.34), (0.26, 60, 0.38, 0.38)]
            case .talk: [(0.00, 67, 0.15, 0.56), (0.12, 71, 0.18, 0.51), (0.24, 69, 0.15, 0.41)]
            case .walk: [(0.00, 48, 0.14, 0.59), (0.11, 53, 0.14, 0.55), (0.22, 48, 0.14, 0.48)]
            case .music: [(0.00, 60, 0.40, 0.46), (0.14, 67, 0.33, 0.41), (0.28, 64, 0.30, 0.40),
                          (0.42, 69, 0.35, 0.39), (0.56, 72, 0.44, 0.42)]
            case .play: [(0.00, 64, 0.18, 0.60), (0.10, 69, 0.18, 0.48), (0.20, 73, 0.19, 0.47)]
            case .discovery: [(0.00, 65, 0.36, 0.54), (0.10, 72, 0.36, 0.42), (0.20, 76, 0.44, 0.44),
                              (0.32, 84, 0.51, 0.29)]
            }
        }
    }

    static let shared = PebbleAudio()

    private var effect: AVAudioPlayer?
    private var song: AVAudioPlayer?
    private var effectCache: [Cue: Data] = [:]
    private var wantsMusic = false
    private var assemblingMusic = false
    private var preparedSession = false

    private init() {}

    func play(_ cue: Cue) {
        guard prepareSession() else { return }
        let data = effectCache[cue] ?? ToneBank.sound(cue.notes)
        effectCache[cue] = data
        guard let player = try? AVAudioPlayer(data: data) else { return }
        effect?.stop() // Never stack rapid taps.
        player.volume = 0.32
        effect = player
        player.play()
    }

    func setMusic(_ enabled: Bool) {
        wantsMusic = enabled
        guard enabled else {
            song?.pause()
            return
        }
        if let song {
            guard !song.isPlaying, prepareSession() else { return }
            song.play()
            return
        }
        guard !assemblingMusic else { return }
        assemblingMusic = true
        Task { [weak self] in
            let data = await Task.detached(priority: .utility) { ToneBank.fieldNotesLoop() }.value
            guard let self else { return }
            assemblingMusic = false
            guard let player = try? AVAudioPlayer(data: data) else { return }
            player.volume = 0.20
            player.numberOfLoops = -1
            song = player
            if wantsMusic, prepareSession() { player.play() }
        }
    }

    func stopEffects() { effect?.stop() }

    func suspend() {
        stopEffects()
        setMusic(false)
        if preparedSession {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            preparedSession = false
        }
    }

    private func prepareSession() -> Bool {
        guard !preparedSession else { return true }
        let session = AVAudioSession.sharedInstance()
        do {
            // Ambient mixes with other apps and respects the hardware silent setting.
            try session.setCategory(.ambient)
            try session.setActive(true)
            preparedSession = true
            return true
        } catch {
            return false // Audio is optional; care and play are still available.
        }
    }
}

#endif

enum ToneBank {
    typealias Note = (start: Double, midi: Int, length: Double, gain: Double)

    static let rate = 22_050

    static func sound(_ notes: [Note]) -> Data {
        render(notes, duration: (notes.map { $0.start + $0.length }.max() ?? 0) + 0.025)
    }

    /// A four-bar original arpeggio. Notes fade completely before the repeat.
    static func fieldNotesLoop() -> Data {
        let chords = [
            [48, 60, 64, 67, 71],
            [45, 57, 60, 64, 67],
            [41, 57, 60, 64, 69],
            [43, 55, 62, 65, 69]
        ]
        let beat = 0.88, step = beat / 2
        let order = [1, 3, 2, 4, 3, 2, 4, 3]
        return render(chords.enumerated().flatMap { bar, chord -> [Note] in
            let downbeat = Double(bar) * beat * 4
            let plucks: [Note] = order.enumerated().map { i, note in
                (downbeat + Double(i) * step, chord[note], i == 7 ? 0.34 : 0.65,
                 i.isMultiple(of: 2) ? 0.29 : 0.23)
            }
            return [(downbeat, chord[0], 1.82, 0.30), (downbeat + beat * 2, chord[0] + 12, 1.20, 0.14)] + plucks
        }, duration: Double(chords.count) * beat * 4)
    }

    private static func render(_ notes: [Note], duration: Double) -> Data {
        let samples = Int(duration * Double(rate))
        var mixed = [Double](repeating: 0, count: samples)
        for note in notes {
            let begin = Int(note.start * Double(rate))
            let count = min(samples - begin, Int(note.length * Double(rate)))
            guard count > 0 else { continue }
            let angular = 2 * Double.pi * 440 * pow(2, Double(note.midi - 69) / 12) / Double(rate)
            let attack = max(1.0, min(Double(count) * 0.22, 0.018 * Double(rate)))
            for i in 0..<count {
                let p = Double(i)
                let phase = p * angular
                let tail = max(0, 1 - p / Double(count - 1 > 0 ? count - 1 : 1))
                let envelope = min(1, p / attack) * tail * tail
                let tone = 0.84 * sin(phase) + 0.12 * sin(2 * phase) + 0.04 * sin(3 * phase)
                mixed[begin + i] += note.gain * envelope * tone * 0.75
            }
        }

        // Linear PCM, mono, 16-bit little-endian. Values are bounded at conversion.
        var data = Data(capacity: 44 + samples * 2)
        func tag(_ value: String) { data.append(contentsOf: value.utf8) }
        func number<T: FixedWidthInteger>(_ value: T) {
            var le = value.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }
        tag("RIFF"); number(UInt32(36 + samples * 2)); tag("WAVE")
        tag("fmt "); number(UInt32(16)); number(UInt16(1)); number(UInt16(1))
        number(UInt32(rate)); number(UInt32(rate * 2)); number(UInt16(2)); number(UInt16(16))
        tag("data"); number(UInt32(samples * 2))
        for sample in mixed { number(Int16(max(-1, min(1, sample)) * Double(Int16.max))) }
        return data
    }
}
