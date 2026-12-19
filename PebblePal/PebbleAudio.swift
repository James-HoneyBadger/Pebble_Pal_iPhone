import Foundation

#if os(iOS)
import AVFoundation

/// Plays Pebble Pal's original, bundled-in-code sounds. No input, files, or networking.
@MainActor final class PebbleAudio {
    typealias Cue = ToneBank.Effect

    static let shared = PebbleAudio()

    private var effect: AVAudioPlayer?
    private var song: AVAudioPlayer?
    private struct CueKey: Hashable { let cue: Cue; let variant: Int }
    private var effectCache: [CueKey: Data] = [:]
    private var wantsMusic = false
    private var habitat: ToneBank.Habitat = .meadow
    private var songHabitat: ToneBank.Habitat?
    private var assemblingHabitat: ToneBank.Habitat?
    private var musicCache: [ToneBank.Habitat: Data] = [:]
    private var fadingSong: AVAudioPlayer?
    private var fadeTask: Task<Void, Never>?
    private let session = PalAudioSession()
    private var isForeground = true
    private var sessionEpoch = 0
    private var effectToken = 0
    private var duckTask: Task<Void, Never>?
    private var isDucking = false

    private init() {}

    func play(_ cue: Cue, variant: Int = 0) {
        guard isForeground else { return }
        effectToken &+= 1
        let token = effectToken, epoch = sessionEpoch
        let variant = ((variant % 3) + 3) % 3
        let key = CueKey(cue: cue, variant: variant)
        let cached = effectCache[key]
        Task { [weak self] in
            let data: Data
            if let cached { data = cached }
            else { data = await Task.detached(priority: .userInitiated) { ToneBank.effect(cue, variant: variant) }.value }
            guard let self, effectToken == token, isForeground,
                  await session.setActive(true, epoch: epoch),
                  effectToken == token, isForeground, sessionEpoch == epoch else { return }
            effectCache[key] = data
            guard let player = try? AVAudioPlayer(data: data) else { return }
            effect?.stop()
            player.volume = cue == .music ? 0.41 : 0.44
            effect = player
            if player.play(), cue == .music { duckSong(for: player.duration) }
            else { restoreSong() }
        }
    }

    /// The stable saved habitat IDs are shared with the visual card.
    func selectHabitat(_ scene: String) {
        let next = ToneBank.Habitat(rawValue: scene) ?? .meadow
        guard habitat != next else { return }
        habitat = next
        refreshMusic()
    }

    func setMusic(_ enabled: Bool) {
        wantsMusic = enabled
        guard enabled else {
            song?.pause()
            endCrossfade()
            return
        }
        refreshMusic()
    }

    private func refreshMusic() {
        guard wantsMusic, isForeground else { return }
        if songHabitat == habitat, song != nil {
            startSongIfAllowed(crossfade: false)
            return
        }
        if let data = musicCache[habitat] {
            let previous = song
            guard let replacement = try? AVAudioPlayer(data: data) else { return }
            replacement.numberOfLoops = -1
            replacement.volume = 0
            endCrossfade()
            song = replacement
            songHabitat = habitat
            if let previous, previous.isPlaying { fadingSong = previous }
            startSongIfAllowed(crossfade: true)
            return
        }
        guard assemblingHabitat == nil else { return }
        let requested = habitat
        assemblingHabitat = requested
        Task { [weak self] in
            let data = await Task.detached(priority: .utility) {
                guard let url = Bundle.main.url(forResource: requested.soundtrackFile, withExtension: "m4a", subdirectory: "Soundtrack") else { return nil as Data? }
                return try? Data(contentsOf: url)
            }.value
            guard let self else { return }
            assemblingHabitat = nil
            guard let data else { return } // Fail silent; do not substitute a short synthetic loop.
            musicCache[requested] = data
            refreshMusic()
        }
    }

    private func startSongIfAllowed(crossfade: Bool) {
        guard wantsMusic, isForeground, let song, !song.isPlaying else { return }
        let epoch = sessionEpoch
        let requested = songHabitat
        Task { [weak self] in
            guard let self, await session.setActive(true, epoch: epoch), sessionEpoch == epoch,
                  isForeground, wantsMusic, habitat == requested, songHabitat == requested,
                  let song = self.song, !song.isPlaying else { return }
            let target: Float = isDucking ? 0.065 : 0.20
            guard crossfade || fadingSong != nil else {
                song.volume = target
                song.play()
                return
            }
            song.volume = 0
            if song.play() {
                song.setVolume(target, fadeDuration: 0.24)
                fadingSong?.setVolume(0, fadeDuration: 0.21)
                fadeTask?.cancel()
                fadeTask = Task { [weak self] in
                    do { try await Task.sleep(for: .milliseconds(240)) } catch { return }
                    guard !Task.isCancelled else { return }
                    self?.endCrossfade()
                }
            } else {
                endCrossfade()
            }
        }
    }

    private func endCrossfade() {
        fadeTask?.cancel()
        fadeTask = nil
        fadingSong?.stop()
        fadingSong = nil
    }

    func stopEffects() {
        effectToken &+= 1
        effect?.stop()
        restoreSong()
    }

    private func duckSong(for duration: TimeInterval) {
        duckTask?.cancel()
        isDucking = true
        song?.setVolume(0.065, fadeDuration: 0.14)
        fadingSong?.setVolume(0, fadeDuration: 0.14)
        duckTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(duration)) } catch { return }
            guard !Task.isCancelled else { return }
            self?.restoreSong()
        }
    }

    private func restoreSong() {
        duckTask?.cancel()
        duckTask = nil
        guard isDucking else { return }
        isDucking = false
        song?.setVolume(0.20, fadeDuration: 0.24)
    }

    func resume() {
        if !isForeground {
            isForeground = true
            sessionEpoch &+= 1
        }
    }

    func suspend() {
        isForeground = false
        sessionEpoch &+= 1
        stopEffects()
        setMusic(false)
        let epoch = sessionEpoch
        Task { _ = await session.setActive(false, epoch: epoch) }
    }
}

/// Session activation can block. Keep it serialized off the UI actor and reject
/// older work if the user backgrounds or reopens the app during an audio request.
private actor PalAudioSession {
    private var latestEpoch = 0
    private var active = false

    func setActive(_ requested: Bool, epoch: Int) -> Bool {
        guard epoch >= latestEpoch else { return false }
        latestEpoch = epoch
        guard active != requested else { return true }
        let session = AVAudioSession.sharedInstance()
        do {
            if requested {
                try session.setCategory(.ambient)
                try session.setActive(true)
            } else {
                try session.setActive(false, options: .notifyOthersOnDeactivation)
            }
            active = requested
            return true
        } catch {
            return false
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


    // Dry foley is band-limited, shaped noise with a little body resonance. A seeded
    // generator makes each recording repeatable across plays, without bundled samples.
    private struct Grain {
        let at, length, gain, lowHz, highHz, bodyHz, roughness: Double
        init(_ at: Double, _ length: Double, _ gain: Double, _ low: Double, _ high: Double,
             _ body: Double = 0, _ roughness: Double = 0.3) {
            self.at = at; self.length = length; self.gain = gain
            lowHz = low; highHz = high; bodyHz = body; self.roughness = roughness
        }
    }
    private struct Chirp {
        let at, length, gain, from, to: Double
        init(_ at: Double, _ length: Double, _ gain: Double, _ from: Double, _ to: Double) {
            self.at = at; self.length = length; self.gain = gain; self.from = from; self.to = to
        }
    }

    enum Effect: String, Hashable, CaseIterable, Sendable {
        case pet, feed, polish, sleep, talk, walk, music, play, discovery
        case keepsake, dress, scene, trail
    }

    static func effect(_ cue: Effect, variant: Int = 0) -> Data {
        let v = ((variant % 3) + 3) % 3
        return switch cue {
        case .pet:
            // Two close, soft fingertip pats and a short rub against the stone.
            render([], grains: [.init(0.008, 0.097, 1.10, 170, 1300, 180, 0.18),
                                 .init(0.11, 0.19, 0.72, 220, 1700, 130, 0.42),
                                 .init(0.20, 0.076, 0.69, 180, 1500, 165)],
                   variation: v, duration: 0.335)
        case .feed:
            // Two irregular bites. Small brittle clicks, not a pitched reward beep.
            render([], grains: [.init(0.006, 0.058, 1.10, 520, 4300, 1550, 0.62),
                                 .init(0.024, 0.034, 0.84, 1100, 5300, 2310, 0.65),
                                 .init(0.048, 0.045, 0.58, 660, 3850, 1820, 0.8),
                                 .init(0.148, 0.075, 1.06, 480, 4100, 1280, 0.87),
                                 .init(0.170, 0.032, 0.77, 1190, 4600, 2110, 0.69),
                                 .init(0.211, 0.061, 0.52, 580, 2780, 1040, 0.71)],
                   variation: v, duration: 0.32)
        case .polish:
            // A couple of longer brush strokes, then a bright glassy glint.
            render([(0.44, 81, 0.22, 0.39), (0.49, 88, 0.28, 0.26)],
                   grains: [.init(0.01, 0.23, 1.15, 240, 2800, 0, 0.29),
                            .init(0.204, 0.23, 0.92, 330, 3700, 0, 0.35)],
                   variation: v, duration: 0.82)
        case .sleep:
            render([(0.00, 72, 0.43, 0.36), (0.20, 69, 0.45, 0.31), (0.39, 67, 0.62, 0.34),
                    (0.60, 64, 0.65, 0.31), (0.78, 60, 0.70, 0.29), (0.78, 55, 0.65, 0.13)],
                   duration: 1.55)
        case .talk:
            render([], chirps: [.init(0.015, 0.117, 0.38, 365, 563),
                                .init(0.151, 0.118, 0.37, 500, 323),
                                .init(0.286, 0.146, 0.34, 350, 532),
                                .init(0.419, 0.083, 0.18, 501, 461)],
                   duration: 0.555)
        case .walk:
            // Four short heel/toe impacts in soft gravel, at an easy pace.
            render([], grains: [.init(0.005, 0.090, 1.13, 105, 1900, 104, 0.28),
                                 .init(0.040, 0.061, 0.54, 370, 2350, 175, 0.61),
                                 .init(0.206, 0.099, 1.04, 125, 2060, 98, 0.31),
                                 .init(0.241, 0.051, 0.43, 430, 2730, 151, 0.65),
                                 .init(0.424, 0.102, 1.10, 108, 1910, 112, 0.30),
                                 .init(0.461, 0.058, 0.51, 510, 3000, 175, 0.70),
                                 .init(0.645, 0.120, 0.96, 126, 1830, 96, 0.30),
                                 .init(0.686, 0.058, 0.46, 420, 2570, 144, 0.60)],
                   variation: v, duration: 0.84)
        case .music:
            littleRecital(variant: v)
        case .play:
            sound([(0.00, 64, 0.18, 0.60), (0.10, 69, 0.18, 0.48), (0.20, 73, 0.19, 0.47)])
        case .discovery:
            sound([(0.00, 65, 0.36, 0.54), (0.10, 72, 0.36, 0.42), (0.20, 76, 0.44, 0.44),
                   (0.32, 84, 0.51, 0.29)])
        case .keepsake:
            render([(0.02, 72, 0.36, 0.43), (0.12, 77, 0.38, 0.38), (0.23, 81, 0.55, 0.34)],
                   grains: [.init(0.007, 0.09, 0.63, 400, 2100, 470, 0.32)],
                   variation: v, duration: 0.84)
        case .dress:
            render([(0.13, 79, 0.19, 0.25)],
                   grains: [.init(0.01, 0.15, 0.87, 320, 2600, 0, 0.38),
                            .init(0.11, 0.077, 0.54, 180, 1200, 241, 0.24)],
                   variation: v, duration: 0.37)
        case .scene:
            render([(0.03, 60, 0.43, 0.41), (0.13, 67, 0.39, 0.35), (0.24, 74, 0.37, 0.32)],
                   grains: [.init(0.01, 0.28, 0.34, 240, 950, 0, 0.32)], variation: v, duration: 0.67)
        case .trail:
            render([(0.18, 65, 0.24, 0.39), (0.28, 69, 0.24, 0.33)],
                   grains: [.init(0.015, 0.11, 0.87, 125, 1700, 113, 0.4),
                            .init(0.096, 0.10, 0.74, 190, 2050, 135, 0.47)],
                   variation: v, duration: 0.58)
        }
    }

    /// A small two-voice tune with a cadence and a separate character from the arpeggio.
    private static func littleRecital(variant: Int) -> Data {
        if variant == 1 {
            // A light walk: an uneven hop, an answering phrase and a settled final chord.
            let tune: [Note] = [(0.03, 72, 0.34, 0.52), (0.29, 76, 0.26, 0.51),
                                (0.52, 79, 0.50, 0.55), (1.05, 77, 0.24, 0.43),
                                (1.28, 74, 0.48, 0.46), (1.80, 71, 0.32, 0.49),
                                (2.06, 74, 0.32, 0.46), (2.27, 77, 0.47, 0.45),
                                (2.82, 76, 0.28, 0.53), (3.08, 72, 0.30, 0.46),
                                (3.32, 67, 0.48, 0.44), (3.72, 72, 0.98, 0.50),
                                (3.82, 76, 0.77, 0.26)]
            let bass: [Note] = [(0.03, 48, 0.60, 0.28), (0.82, 55, 0.43, 0.18),
                                (1.26, 53, 0.68, 0.24), (2.05, 55, 0.73, 0.22),
                                (2.84, 53, 0.57, 0.22), (3.72, 48, 0.97, 0.29)]
            return render(tune + bass, duration: 4.88)
        }
        if variant == 2 {
            // Dusk: a sparse chiming melody against a descending bass.
            let tune: [Note] = [(0.06, 81, 0.63, 0.44), (0.48, 84, 0.63, 0.32),
                                (0.98, 83, 0.68, 0.42), (1.48, 79, 0.69, 0.40),
                                (2.01, 77, 0.93, 0.39), (2.61, 81, 0.61, 0.39),
                                (3.02, 79, 0.83, 0.41), (3.56, 76, 0.78, 0.41),
                                (4.12, 77, 1.05, 0.43), (4.27, 81, 0.79, 0.24)]
            let bass: [Note] = [(0.02, 53, 1.14, 0.24), (1.04, 52, 1.18, 0.22),
                                (2.06, 50, 1.08, 0.22), (3.08, 48, 1.06, 0.24),
                                (4.10, 53, 1.10, 0.25)]
            return render(tune + bass, duration: 5.42)
        }
        let melody: [Note] = [(0.03, 69, 0.34, 0.57), (0.34, 72, 0.33, 0.49),
                              (0.65, 74, 0.45, 0.50), (0.99, 77, 0.63, 0.51),
                              (1.58, 76, 0.37, 0.46), (1.90, 74, 0.36, 0.43),
                              (2.20, 72, 0.54, 0.49), (2.66, 69, 0.48, 0.46),
                              (3.11, 65, 0.38, 0.48), (3.41, 69, 0.39, 0.46),
                              (3.72, 67, 0.49, 0.44), (4.12, 65, 1.12, 0.50)]
        let bass: [Note] = [(0.03, 53, 0.66, 0.28), (0.66, 60, 0.55, 0.19),
                            (1.24, 50, 0.60, 0.28), (1.87, 57, 0.49, 0.19),
                            (2.51, 46, 0.68, 0.27), (3.10, 53, 0.59, 0.19),
                            (3.72, 48, 0.44, 0.23), (4.12, 53, 1.12, 0.28),
                            (4.19, 60, 0.92, 0.14)]
        return render(melody + bass, duration: 5.35)
    }


    enum Habitat: String, CaseIterable, Sendable {
        case meadow = "Meadow", beach = "Beach", space = "Space"
        var soundtrackFile: String {
            switch self { case .meadow: "Willow-Morning"; case .beach: "Tides-and-Treasures"; case .space: "Quiet-Constellations" }
        }
    }

    private enum Voice { case wood, string, glass, pad }
    private typealias Part = (note: Note, voice: Voice)

    /// Original arrangements with different grooves, voicings and harmonic arcs.
    /// Bounded (32 beats) and scored so notes fade before their end-of-loop pickup.
    static func habitatLoop(_ habitat: Habitat) -> Data {
        let tempo: Double
        let chords: [[Int]]
        let accents: [Int]
        let bassRhythm: [Double]
        let leadRhythm: [Double]
        let compRhythm: [Double]
        let bassVoice: Voice
        let leadVoice: Voice
        let compVoice: Voice
        switch habitat {
        case .meadow:
            tempo = 0.92 // Lilting wooden keys, including a syncopated garden-walk motif.
            chords = [[48,60,64,67,71], [45,57,60,64,67], [41,57,60,65,69], [43,55,62,65,71],
                      [45,57,60,64,69], [41,57,60,64,65], [38,53,57,60,65], [43,55,62,67,71]]
            accents = [4,3,2,3,4,4,3,2]
            bassRhythm = [0, 2]
            leadRhythm = [0.50, 1.26, 2.45, 3.26]
            compRhythm = [0.16, 1.05, 2.09, 3.06]
            bassVoice = .wood; leadVoice = .wood; compVoice = .string
        case .beach:
            tempo = 0.98 // Staccato strings on the off-beats, with a warm tide-pool bass.
            chords = [[50,54,57,59,64], [47,54,57,62,66], [43,54,59,62,66], [45,52,57,59,67],
                      [50,54,57,62,66], [40,55,59,62,66], [42,54,57,61,64], [45,55,57,61,64]]
            accents = [3,2,4,3,2,4,3,1]
            bassRhythm = [0, 1.80, 2.68]
            leadRhythm = [0.77, 1.53, 2.78, 3.54]
            compRhythm = [0.55, 1.20, 2.56, 3.27]
            bassVoice = .wood; leadVoice = .string; compVoice = .string
        case .space:
            tempo = 1.16 // Slow floating pads and sparse, high glass notes.
            chords = [[45,57,60,64,71], [41,57,60,64,67], [48,55,64,69,74], [43,55,62,66,71],
                      [50,57,65,69,76], [45,57,60,64,71], [41,57,60,64,72], [47,57,62,66,71]]
            accents = [4,2,3,4,3,2,4,3]
            bassRhythm = [0]
            leadRhythm = [0.82, 2.40, 3.33]
            compRhythm = [0.06, 0.15, 0.24]
            bassVoice = .pad; leadVoice = .glass; compVoice = .pad
        }
        var parts: [Part] = []
        var textures: [Grain] = []
        func add(_ bar: Int, _ beat: Double, _ midi: Int, _ hold: Double, _ gain: Double, _ voice: Voice) {
            let at = (Double(bar) * 4 + beat) * tempo
            let end = Double(chords.count) * 4 * tempo
            let length = min(hold * tempo, (end - at) - 0.065)
            if length > 0 {
                let balance = habitat == .space ? 0.65 : 1.50
                parts.append(((at, midi, length, gain * balance), voice))
            }
        }
        for (bar, chord) in chords.enumerated() {
            for (i, beat) in bassRhythm.enumerated() {
                let tone = i == 0 ? chord[0] : (i == 1 && habitat == .beach ? chord[0] + 7 : chord[0] + 12)
                add(bar, beat, tone, habitat == .space ? 3.70 : (i == 0 ? 1.30 : 0.68),
                    i == 0 ? 0.25 : 0.17, bassVoice)
            }
            for (i, beat) in compRhythm.enumerated() {
                let degree = i % 3 + 1
                add(bar, beat, chord[degree], habitat == .space ? 3.50 : (habitat == .beach ? 0.33 : 0.52),
                    habitat == .space ? 0.115 : 0.15, compVoice)
                if habitat == .beach {
                    // Spread a chord into two quiet, near-adjacent string plucks.
                    add(bar, beat + 0.028, chord[degree == 3 ? 4 : degree + 1], 0.33, 0.105, .string)
                }
            }
            for (i, beat) in leadRhythm.enumerated() {
                if habitat == .space && i > 0 && (bar + i).isMultiple(of: 3) { continue }
                let lead = [accents[bar], 2, 3, 1][i]
                let octave = habitat == .beach && i.isMultiple(of: 2) ? 0 : 12
                add(bar, beat, chord[lead] + octave, habitat == .space ? 1.56 : 0.57,
                    i == 0 ? 0.25 : 0.19, leadVoice)
            }
            if habitat == .beach, bar == 3 || bar == 7 {
                // A faint wave-shaped texture twice a loop, not a constant noise bed.
                textures.append(.init((Double(bar) * 4 + 1.3) * tempo, 0.78, 0.11, 270, 950, 0, 0.12))
            }
        }
        return render([], grains: textures, parts: parts, duration: Double(chords.count) * 4 * tempo)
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

    private static func render(_ notes: [Note], grains: [Grain] = [], chirps: [Chirp] = [],
                               parts: [Part] = [], variation: Int = 0, duration: Double) -> Data {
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


        for (index, grain) in grains.enumerated() {
            let drift = Double(variation * ((index * 11 + 5) % 9)) / 1000
            let start = Int((grain.at + drift) * Double(rate))
            let length = min(samples - start, Int(grain.length * Double(rate)))
            guard length > 1 else { continue }
            var state = UInt64(start + length * 7 + 18397 + variation * 53003)
            let low = 1 - exp(-2 * Double.pi * grain.lowHz / Double(rate))
            let high = 1 - exp(-2 * Double.pi * grain.highHz / Double(rate))
            let phase = 2 * Double.pi * grain.bodyHz / Double(rate)
            var below = 0.0, around = 0.0, wobble = 0.0
            for i in 0..<length {
                state = state &* 6364136223846793005 &+ 1442695040888963407
                let noise = Double((state >> 40) & 0xFF_FFFF) / 8_388_608 - 1
                below += low * (noise - below)
                around += high * (noise - around)
                wobble += 0.073 * (abs(noise) - wobble)
                let progress = Double(i) / Double(length - 1)
                let attack = min(1, progress * 17)
                let fall = 1 - progress
                let envelope = attack * fall * fall
                let body = grain.bodyHz == 0 ? 0 : sin(Double(i) * phase) * 0.19 * fall
                let grit = (around - below) * (1 + grain.roughness * (wobble * 2 - 1))
                mixed[start + i] += (grit + body) * envelope * grain.gain * 0.70
            }
        }
        for chirp in chirps {
            let start = Int(chirp.at * Double(rate))
            let length = min(samples - start, Int(chirp.length * Double(rate)))
            guard length > 1 else { continue }
            let ramp = chirp.to - chirp.from
            var phase = 0.0
            for i in 0..<length {
                let progress = Double(i) / Double(length - 1)
                let bend = progress * (0.63 + progress * 0.37)
                let tremor = sin(progress * 7 * Double.pi) * 14
                phase += 2 * Double.pi * (chirp.from + ramp * bend + tremor) / Double(rate)
                let envelope = max(0, sin(Double.pi * progress))
                let voice = sin(phase) * 0.66 + sin(phase * 2) * 0.23 + sin(phase * 3) * 0.11
                mixed[start + i] += voice * envelope * envelope * chirp.gain * 0.75
            }
        }


        for (note, voice) in parts {
            let begin = Int(note.start * Double(rate))
            let count = min(samples - begin, Int(note.length * Double(rate)))
            guard count > 1 else { continue }
            let angle = 2 * Double.pi * 440 * pow(2, Double(note.midi - 69) / 12) / Double(rate)
            let attack = max(1, min(Double(count) * 0.28, Double(rate) * (voice == .pad ? 0.24 : 0.013)))
            for i in 0..<count {
                let p = Double(i), phase = p * angle
                let tail = max(0, 1 - p / Double(count - 1))
                let start = min(1, p / attack)
                let tone: Double, envelope: Double
                switch voice {
                case .wood:
                    tone = 0.77 * sin(phase) + 0.17 * sin(phase * 2) + 0.06 * sin(phase * 3)
                    envelope = start * tail * tail
                case .string:
                    tone = 0.64 * sin(phase) + 0.22 * sin(phase * 2) + 0.095 * sin(phase * 3) + 0.045 * sin(phase * 4)
                    envelope = start * tail * tail * tail
                case .glass:
                    tone = 0.71 * sin(phase) + 0.21 * sin(phase * 2.015) + tail * 0.08 * sin(phase * 3.15)
                    envelope = start * tail * tail
                case .pad:
                    tone = 0.71 * sin(phase) + 0.19 * sin(phase * 1.004) + 0.10 * sin(phase * 2.007)
                    envelope = start * start * min(1, tail * 3) * min(1, tail * 3)
                }
                mixed[begin + i] += tone * envelope * note.gain * 0.64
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
        for (index, sample) in mixed.enumerated() {
            // An 8 ms boundary fade on habitat loops keeps the digital seam quiet.
            let edge = parts.isEmpty ? 1 : min(1, Double(min(index, samples - 1 - index)) / 176)
            number(Int16(max(-1, min(1, sample * edge)) * Double(Int16.max)))
        }
        return data
    }
}
