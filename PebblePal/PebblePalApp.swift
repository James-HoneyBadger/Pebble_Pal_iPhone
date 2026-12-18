import SwiftUI
import Combine
import UIKit

struct PalReaction: Equatable {
    let sequence: Int
    let care: Care
}

@MainActor final class PetStore: ObservableObject {
    @Published var pet: Pet
    @Published var message = "Hello, friend!"
    @Published var storageError = false
    @Published var recoveredSave = false
    @Published private(set) var reaction: PalReaction?
    private var reactionSequence = 0
#if DEBUG
    private var savedPlaySession: (pet: Pet, message: String)?
#endif
    private var unreadableSave = false
    @AppStorage("soundEnabled") private(set) var sound = true
    @AppStorage("musicEnabled") private(set) var music = false
    private let url: URL
    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        url = base.appendingPathComponent("PebblePal/pet.json")
        let loaded = PetPersistence.load(from: url)
        pet = loaded.pet
        recoveredSave = loaded.recovered
        unreadableSave = loaded.unreadable
        storageError = loaded.unreadable
        pet.visit(); save()
    }
    func save() {
#if DEBUG
        if savedPlaySession != nil {
            pet.refillPlayMeters()
            return
        }
#endif
        guard !unreadableSave else { return }
        do {
            try PetPersistence.save(pet, to: url)
            storageError = false
        } catch { storageError = true }
    }
    func act(_ care: Care, snack: Snack? = nil) {
        let before = pet.counts[care.rawValue, default: 0]
        message = pet.care(care, snack: snack)
        if pet.counts[care.rawValue, default: 0] > before {
            reactionSequence &+= 1
            reaction = PalReaction(sequence: reactionSequence, care: care)
            let cue: PebbleAudio.Cue = switch care {
            case .pet: .pet
            case .feed: .feed
            case .polish: .polish
            case .sleep: .sleep
            case .talk: .talk
            case .walk: .walk
            case .music: .music
            }
            playCue(cue)
        }
        save()
    }
    func playCue(_ cue: PebbleAudio.Cue) {
        if sound { PebbleAudio.shared.play(cue) }
    }
    func toggleSounds() {
        objectWillChange.send()
        sound.toggle()
        if !sound { PebbleAudio.shared.stopEffects() }
    }
    func toggleMusic() {
        objectWillChange.send()
        music.toggle()
        PebbleAudio.shared.setMusic(music)
    }
    func updateAudio(active: Bool) {
        if active {
            PebbleAudio.shared.resume()
            PebbleAudio.shared.setMusic(music)
        } else {
            PebbleAudio.shared.suspend()
        }
    }
    func tick() { pet.advance(); save() }
    func visit() { pet.visit(); save() }
#if DEBUG
    func toggleUnlockedVisit() {
        if let original = savedPlaySession {
            pet = original.pet
            message = original.message
            savedPlaySession = nil
            return
        }
        savedPlaySession = (pet, message)
        pet = pet.unlockedPlayCopy()
        message = "A little magic. Everything is unlocked for this visit."
    }
#endif
    func reset() {
#if DEBUG
        if savedPlaySession != nil {
            toggleUnlockedVisit()
            return
        }
#endif
        do {
            try PetPersistence.reset(at: url)
            pet = Pet(); message = "Hello, friend!"
            storageError = false; unreadableSave = false; recoveredSave = false; save()
        } catch { storageError = true }
    }
}

@main struct PebblePalApp: App {
    @StateObject private var store = PetStore()
    @Environment(\.scenePhase) var phase
    let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()
    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(store)
                .onAppear { store.updateAudio(active: phase == .active) }
                .onReceive(timer) { _ in if phase == .active { store.tick() } }
                .onChange(of: phase) { _, value in
                    store.updateAudio(active: value == .active)
                    if value == .active { store.visit() } else { store.save() }
                }
        }
    }
}


/// Pebble Pal's field-guide palette keeps labels readable in both appearances.
private enum FieldGuide {
    static let moss = Color(red: 0.16, green: 0.40, blue: 0.34)
    static let paper = Color(uiColor: .systemGroupedBackground)
    static let card = Color(uiColor: .secondarySystemGroupedBackground)

    static func panel(_ corner: CGFloat = 24) -> some View {
        RoundedRectangle(cornerRadius: corner, style: .continuous)
            .fill(card)
            .overlay(RoundedRectangle(cornerRadius: corner, style: .continuous)
                .strokeBorder(.primary.opacity(0.07), lineWidth: 1))
    }

    static func label(_ title: String) -> some View {
        Text(title).font(.system(.title3, design: .serif, weight: .semibold))
            .accessibilityAddTraits(.isHeader)
    }
}

struct RockShape: Shape {
    func path(in r: CGRect) -> Path {
        let w = r.width, h = r.height
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: r.minX + w*x, y: r.minY + h*y)
        }
        var p = Path()
        p.move(to: point(0.07, 0.73))
        p.addCurve(to: point(0.23, 0.22), control1: point(0.01, 0.55), control2: point(0.10, 0.33))
        p.addCurve(to: point(0.67, 0.12), control1: point(0.38, 0.08), control2: point(0.53, 0.07))
        p.addCurve(to: point(0.93, 0.54), control1: point(0.80, 0.16), control2: point(0.91, 0.36))
        p.addCurve(to: point(0.82, 0.86), control1: point(0.99, 0.72), control2: point(0.92, 0.83))
        p.addCurve(to: point(0.07, 0.73), control1: point(0.59, 0.93), control2: point(0.18, 0.90))
        p.closeSubpath()
        return p
    }
}

private enum Habitat: String {
    case meadow = "Meadow", beach = "Beach", space = "Space"

    var caption: String {
        switch self {
        case .meadow: "Fern Hollow"
        case .beach: "Tide Pool"
        case .space: "Moon Garden"
        }
    }
    var symbol: String {
        switch self {
        case .meadow: "leaf.fill"
        case .beach: "water.waves"
        case .space: "moon.stars.fill"
        }
    }
    var sky: [Color] {
        switch self {
        case .meadow: [.init(red: 0.69, green: 0.84, blue: 0.73), .init(red: 0.95, green: 0.90, blue: 0.70)]
        case .beach: [.init(red: 0.56, green: 0.80, blue: 0.84), .init(red: 0.98, green: 0.86, blue: 0.66)]
        case .space: [.init(red: 0.14, green: 0.19, blue: 0.36), .init(red: 0.33, green: 0.29, blue: 0.48)]
        }
    }

    var terrain: [Color] {
        switch self {
        case .meadow: [.init(red: 0.56, green: 0.69, blue: 0.49), .init(red: 0.34, green: 0.53, blue: 0.38),
                       .init(red: 0.57, green: 0.68, blue: 0.43)]
        case .beach: [.init(red: 0.27, green: 0.64, blue: 0.68), .init(red: 0.43, green: 0.73, blue: 0.72),
                      .init(red: 0.87, green: 0.72, blue: 0.48)]
        case .space: [.init(red: 0.35, green: 0.42, blue: 0.55), .init(red: 0.42, green: 0.42, blue: 0.59),
                      .init(red: 0.53, green: 0.46, blue: 0.62)]
        }
    }
}

private struct HabitatIllustration: View {
    let habitat: Habitat

    var body: some View {
        ZStack {
            LinearGradient(colors: habitat.sky, startPoint: .topLeading, endPoint: .bottomTrailing)
            Canvas { context, size in
                let w = size.width, h = size.height
                let sunX = w * (habitat == .space ? 0.76 : 0.77)
                let sunY = h * (habitat == .space ? 0.25 : 0.32)
                let radius = min(w, h) * (habitat == .space ? 0.085 : 0.115)
                context.fill(Path(ellipseIn: CGRect(x: sunX - radius * 1.7, y: sunY - radius * 1.7,
                                                     width: radius * 3.4, height: radius * 3.4)),
                             with: .color(.white.opacity(habitat == .space ? 0.04 : 0.17)))
                context.fill(Path(ellipseIn: CGRect(x: sunX - radius, y: sunY - radius,
                                                     width: radius * 2, height: radius * 2)),
                             with: .color(Color(red: 1, green: 0.96, blue: 0.80).opacity(0.89)))
                if habitat == .space {
                    for i in 0..<35 {
                        let x = CGFloat((i * 47 + 7) % 359) / 360 * w
                        let y = CGFloat((i * 13 + 11) % 157) / 285 * h
                        let r: CGFloat = i.isMultiple(of: 7) ? 2 : 0.9
                        context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)),
                                     with: .color(.white.opacity(i.isMultiple(of: 3) ? 0.72 : 0.36)))
                    }
                    var rings = Path()
                    rings.addEllipse(in: CGRect(x: sunX - radius * 1.5, y: sunY - radius * 0.25,
                                                 width: radius * 3, height: radius * 0.50))
                    context.stroke(rings, with: .color(.white.opacity(0.40)), lineWidth: 1)
                }
                if habitat == .meadow {
                    for i in 0..<4 {
                        var cloud = Path()
                        let x = w * (0.08 + CGFloat(i) * 0.13)
                        let y = h * (0.32 - CGFloat(i % 3) * 0.064)
                        cloud.move(to: CGPoint(x: x, y: y))
                        cloud.addQuadCurve(to: CGPoint(x: x + w * 0.13, y: y + 1),
                                           control: CGPoint(x: x + w * 0.055, y: y - 11))
                        context.stroke(cloud, with: .color(.white.opacity(0.35)), lineWidth: 2)
                    }
                }
                for (i, color) in habitat.terrain.enumerated() {
                    let y = h * (0.56 + CGFloat(i) * 0.106)
                    let amplitude: CGFloat = habitat == .beach ? 11 : (i == 0 ? 33 : 18)
                    var ridge = Path()
                    ridge.move(to: CGPoint(x: 0, y: y))
                    ridge.addCurve(to: CGPoint(x: w, y: y + CGFloat(i * 4)),
                                   control1: CGPoint(x: w * 0.26, y: y - amplitude),
                                   control2: CGPoint(x: w * 0.66, y: y + amplitude * (i == 0 ? 0.25 : 0.85)))
                    ridge.addLine(to: CGPoint(x: w, y: h))
                    ridge.addLine(to: CGPoint(x: 0, y: h))
                    ridge.closeSubpath()
                    context.fill(ridge, with: .color(color))
                }
                for i in 0..<28 {
                    let x = CGFloat((i * 71 + 13) % 293) / 293 * w
                    let y = h * (0.80 + CGFloat((i * 19 + 5) % 93) / 535)
                    let s = CGFloat(2 + i % 4)
                    let tint: Color = i.isMultiple(of: 2) ? .white.opacity(0.29) : .black.opacity(0.15)
                    context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: s * 1.6, height: s * 0.6)),
                                 with: .color(tint))
                    if habitat == .meadow && i.isMultiple(of: 3) {
                        var blade = Path()
                        blade.move(to: CGPoint(x: x, y: y + 3))
                        blade.addQuadCurve(to: CGPoint(x: x - 5, y: y - s * 3),
                                           control: CGPoint(x: x + 3, y: y - s))
                        blade.move(to: CGPoint(x: x, y: y + 3))
                        blade.addQuadCurve(to: CGPoint(x: x + 6, y: y - s * 2),
                                           control: CGPoint(x: x + 1, y: y - s))
                        context.stroke(blade, with: .color(.black.opacity(0.20)),
                                       style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
                    }
                }
            }
        }.accessibilityHidden(true)
    }
}

struct RockView: View {
    let pet: Pet
    var animated = false
    var reaction: PalReaction? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @State private var blinking = false
    @State private var pose = RockPose.rest
    @State private var effect: Care?
    @State private var spread = false
    @State private var chewing = false
    @State private var breathing = false

    private var moves: Bool { animated && !reduceMotion && phase == .active }
    private var blinks: Bool { moves && !pet.sleeping }

    private var shade: Color {
        switch pet.skin {
        case "Marble": .init(red: 0.75, green: 0.74, blue: 0.65)
        case "Obsidian": .init(red: 0.37, green: 0.42, blue: 0.48)
        case "Jade": .init(red: 0.35, green: 0.65, blue: 0.49)
        case "Rose Quartz": .init(red: 0.85, green: 0.51, blue: 0.60)
        case "Gold": .init(red: 0.86, green: 0.60, blue: 0.25)
        case "Crystal": .init(red: 0.44, green: 0.68, blue: 0.79)
        default: .init(red: 0.55, green: 0.54, blue: 0.49)
        }
    }

    private var smile: CGFloat {
        pet.sleeping ? 1.5 : pet.happiness >= 65 ? 9 : pet.happiness >= 30 ? 0 : -6
    }

    var body: some View {
        let shape = RockShape()
        let edge = Color(red: 0.15, green: 0.14, blue: 0.14)
        return ZStack {
            Ellipse().fill(.black.opacity(0.25)).frame(width: 151, height: 17)
                .blur(radius: 5).offset(x: 7, y: 57)
            shape.fill(LinearGradient(stops: [
                .init(color: Color(red: 0.98, green: 0.94, blue: 0.83), location: 0),
                .init(color: shade, location: 0.57),
                .init(color: edge, location: 1)
            ], startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay {
                Canvas { context, size in
                    for i in 0..<146 {
                        let x = CGFloat((i * 53 + 31) % 523) / 523 * size.width
                        let y = CGFloat((i * 23 + i * i * 7) % 487) / 487 * size.height
                        let radius = CGFloat(2 + i % 5) / 3
                        let fleck = CGRect(x: x, y: y, width: radius * (i.isMultiple(of: 4) ? 2.5 : 1.3),
                                            height: radius)
                        context.fill(Path(ellipseIn: fleck),
                                     with: .color(i.isMultiple(of: 2) ? .white.opacity(0.34) : .black.opacity(0.23)))
                    }
                    for i in 0..<3 {
                        let y = size.height * (0.34 + CGFloat(i) * 0.08)
                        var grain = Path()
                        grain.move(to: CGPoint(x: size.width * 0.08, y: y))
                        grain.addQuadCurve(to: CGPoint(x: size.width * 0.83, y: y - 12),
                                           control: CGPoint(x: size.width * 0.38, y: y + 13))
                        context.stroke(grain, with: .color(.white.opacity(pet.skin == "Marble" ? 0.28 : 0.12)),
                                       style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                    }
                }.clipShape(shape)
            }
            .overlay {
                if moves && effect == .polish {
                    GeometryReader { proxy in
                        Capsule()
                            .fill(LinearGradient(colors: [.clear, .white.opacity(0.66), .clear],
                                                 startPoint: .leading, endPoint: .trailing))
                            .frame(width: 54, height: proxy.size.height * 1.4)
                            .rotationEffect(.degrees(25))
                            .offset(x: spread ? proxy.size.width + 20 : -55, y: -22)
                    }
                    .clipShape(shape)
                    .allowsHitTesting(false)
                }
            }
            .overlay(shape.stroke(.white.opacity(0.33), lineWidth: 1))
            .frame(width: 180, height: 125)

            HStack(spacing: 32) {
                ForEach(0..<2) { _ in
                    if pet.sleeping {
                        Path { p in
                            p.move(to: CGPoint(x: 1, y: 3))
                            p.addQuadCurve(to: CGPoint(x: 19, y: 3), control: CGPoint(x: 10, y: 13))
                        }.stroke(edge, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                            .frame(width: 20, height: 21)
                    } else {
                        ZStack(alignment: .topLeading) {
                            Ellipse().fill(edge).frame(width: 15, height: pet.happiness < 30 ? 15 : 21)
                            Circle().fill(.white).frame(width: 4, height: 4).offset(x: 3, y: 3)
                        }
                        .scaleEffect(x: 1, y: blinks && blinking ? 0.10 : 1, anchor: .center)
                        .frame(width: 20, height: 21)
                    }
                }
            }.offset(y: -6)

            HStack(spacing: 68) {
                ForEach(0..<2) { _ in
                    Ellipse().fill(Color(red: 0.91, green: 0.44, blue: 0.41).opacity(0.60))
                        .frame(width: 15, height: 7).blur(radius: 1)
                }
            }.offset(y: 13)

            Group {
                if moves && chewing {
                    Ellipse().fill(edge).frame(width: 11, height: 9)
                } else {
                    Path { p in
                        p.move(to: CGPoint(x: 1, y: 8))
                        p.addQuadCurve(to: CGPoint(x: 23, y: 8), control: CGPoint(x: 12, y: 8 + smile * 2))
                    }.stroke(edge, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        .frame(width: 24, height: 24)
                }
            }.offset(y: 20)

            if let accessory = PalAccessoryStyle(rawValue: pet.accessory) {
                PalAccessoryArtwork(style: accessory)
                    .frame(width: accessory.width, height: accessory.height)
                    .offset(x: accessory.x, y: accessory.y)
            }
        }
        .frame(height: 154)
        .scaleEffect(x: moves ? pose.wide : 1,
                     y: moves ? pose.tall + (breathing && pet.sleeping ? 0.018 : 0) : 1,
                     anchor: .bottom)
        .rotationEffect(.degrees(moves ? pose.tilt : 0), anchor: .bottom)
        .offset(x: moves ? pose.x : 0, y: moves ? pose.y : 0)
        .overlay {
            if moves, let effect {
                CareFlecks(care: effect, sleeping: pet.sleeping, spread: spread)
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: pet.sleeping)
        .task(id: blinks) {
            blinking = false
            guard blinks else { return }
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .seconds(4.6))
                    withAnimation(.easeIn(duration: 0.075)) { blinking = true }
                    try await Task.sleep(for: .milliseconds(95))
                    withAnimation(.easeOut(duration: 0.10)) { blinking = false }
                } catch { return }
            }
        }
        .task(id: moves && pet.sleeping) {
            breathing = false
            guard moves && pet.sleeping else { return }
            while !Task.isCancelled {
                do {
                    withAnimation(.easeInOut(duration: 1.65)) { breathing.toggle() }
                    try await Task.sleep(for: .milliseconds(1650))
                } catch { return }
            }
        }
        .task(id: reaction?.sequence) {
            pose = .rest
            effect = nil
            spread = false
            chewing = false
            guard moves, let reaction, !pet.sleeping || reaction.care == .sleep else { return }
            effect = reaction.care
            withAnimation(.easeOut(duration: 0.12)) {
                pose = RockPose.anticipation(for: reaction.care)
                chewing = reaction.care == .feed || reaction.care == .talk
            }
            do {
                try await Task.sleep(for: .milliseconds(125))
                withAnimation(.spring(response: 0.30, dampingFraction: 0.67)) {
                    pose = RockPose.peak(for: reaction.care, sleeping: pet.sleeping)
                }
                withAnimation(.easeOut(duration: 0.52)) { spread = true }
                try await Task.sleep(for: .milliseconds(175))
                if reaction.care == .walk || reaction.care == .music {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        pose = RockPose(x: -5, y: -3, tilt: -5)
                    }
                } else {
                    withAnimation(.easeOut(duration: 0.14)) { chewing = false }
                }
                try await Task.sleep(for: .milliseconds(180))
                withAnimation(.spring(response: 0.33, dampingFraction: 0.75)) { pose = .rest }
                try await Task.sleep(for: .milliseconds(210))
                withAnimation(.easeOut(duration: 0.15)) { effect = nil }
            } catch { return }
        }
        .accessibilityHidden(true)
    }
}

private struct RockPose {
    var x: CGFloat = 0
    var y: CGFloat = 0
    var tilt: Double = 0
    var wide: CGFloat = 1
    var tall: CGFloat = 1

    static let rest = RockPose()

    static func anticipation(for care: Care) -> RockPose {
        switch care {
        case .pet, .feed: RockPose(y: 3, wide: 1.05, tall: 0.94)
        case .walk: RockPose(x: -5, tilt: -6)
        case .polish: RockPose(tilt: -3)
        case .sleep: RockPose(y: 3, tall: 0.96)
        case .talk, .music: RockPose(tilt: -4)
        }
    }

    static func peak(for care: Care, sleeping: Bool) -> RockPose {
        switch care {
        case .pet: RockPose(y: -11, tilt: 3, wide: 0.95, tall: 1.07)
        case .feed: RockPose(y: -2, tilt: 5, wide: 1.03, tall: 0.98)
        case .polish: RockPose(tilt: 4)
        case .sleep: sleeping ? RockPose(y: 3, tall: 0.96) : RockPose(y: -6, tall: 1.06)
        case .talk: RockPose(y: -2, tilt: 6)
        case .walk: RockPose(x: 10, y: -7, tilt: 8)
        case .music: RockPose(x: 4, y: -3, tilt: 6)
        }
    }
}

private struct CareFlecks: View {
    let care: Care
    let sleeping: Bool
    let spread: Bool
    private var symbol: String {
        switch care {
        case .pet: "heart.fill"
        case .feed: "diamond.fill"
        case .polish: "sparkle"
        case .sleep: sleeping ? "zzz" : "sun.max"
        case .talk: "ellipsis.bubble.fill"
        case .walk: "circle.fill"
        case .music: "music.note"
        }
    }
    private var color: Color {
        switch care {
        case .pet: Color(red: 0.99, green: 0.56, blue: 0.61)
        case .feed, .walk: Color(red: 1, green: 0.83, blue: 0.53)
        case .sleep, .talk: Color(red: 0.86, green: 0.94, blue: 1)
        case .polish, .music: Color(red: 1, green: 0.98, blue: 0.72)
        }
    }
    var body: some View {
        ZStack {
            ForEach(0..<3) { i in
                let sign: CGFloat = i == 1 ? -1 : 1
                let low = care == .walk || care == .feed
                Image(systemName: symbol)
                    .font(.system(size: CGFloat(i == 0 ? 20 : (i == 1 ? 14 : 11)), weight: .semibold))
                    .foregroundStyle(color)
                    .rotationEffect(.degrees(Double(i - 1) * (spread ? 16 : 6)))
                    .offset(x: sign * CGFloat((spread ? 69 : 48) + i * 4),
                            y: low ? CGFloat((spread ? 22 : 12) + i * 6)
                                   : CGFloat((spread ? -51 : -25) - i * 9))
                    .opacity(spread ? (i == 0 ? 0.96 : 0.74) : 0.35)
            }
        }
        .shadow(color: .black.opacity(0.27), radius: 1, y: 1)
        .accessibilityHidden(true)
    }
}

/// Low-rate ambient effects for each backdrop. They stop offscreen and with Reduce Motion.
private struct HabitatGlints: View {
    let habitat: Habitat
    var body: some View {
        TimelineView(.animation(minimumInterval: 0.085)) { time in
            Canvas { context, size in
                let t = time.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 120)
                let w = size.width, h = size.height
                for i in 0..<7 {
                    let n = Double(i)
                    let x = CGFloat(0.07 + n * 0.13 + sin(t * 0.7 + n) * 0.022) * w
                    let y = CGFloat((habitat == .space ? 0.23 : 0.70) + cos(t * 0.86 + n) * 0.057
                                    + Double(i % 3) * 0.046) * h
                    let opacity = 0.22 + 0.34 * (0.5 + 0.5 * sin(t * 1.6 + n))
                    if habitat == .beach {
                        var foam = Path()
                        foam.move(to: CGPoint(x: x, y: y))
                        foam.addQuadCurve(to: CGPoint(x: x + w * 0.075, y: y),
                                          control: CGPoint(x: x + w * 0.033, y: y - 4))
                        context.stroke(foam, with: .color(.white.opacity(opacity)), lineWidth: 1.3)
                    } else {
                        let radius: CGFloat = i.isMultiple(of: 3) ? 2.5 : 1.6
                        context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: radius * 2, height: radius * 2)),
                                     with: .color((habitat == .space ? .white : Color(red: 1, green: 0.95, blue: 0.65))
                                        .opacity(opacity)))
                    }
                }
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

private struct HabitatCard: View {
    let pet: Pet
    var act: (() -> Void)? = nil
    var reaction: PalReaction? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @State private var visible = false

    private var habitat: Habitat { Habitat(rawValue: pet.scene) ?? .meadow }

    var body: some View {
        ZStack(alignment: .topLeading) {
            HabitatIllustration(habitat: habitat)
            if act != nil && visible && !reduceMotion && phase == .active {
                HabitatGlints(habitat: habitat)
            }
            VStack {
                Spacer(minLength: 65)
                if let act {
                    Button(action: act) {
                        RockView(pet: pet, animated: true, reaction: reaction)
                            .frame(maxWidth: .infinity).contentShape(Rectangle())
                    }
                    .buttonStyle(PebbleTouchStyle())
                    .accessibilityLabel("Pet \(pet.name)")
                    .accessibilityHint(pet.sleeping ? "Give your sleeping pal a gentle pat" : "Give your pal a friendly pat")
                    .accessibilityIdentifier("petRock")
                } else {
                    RockView(pet: pet).frame(maxWidth: .infinity)
                }
                Spacer(minLength: 12)
            }
            Label(habitat.caption, systemImage: habitat.symbol)
                .font(.system(.caption, design: .serif, weight: .semibold))
                .foregroundStyle(Color(red: 0.19, green: 0.23, blue: 0.20))
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(Color(red: 1, green: 0.98, blue: 0.92), in: Capsule())
                .padding(13)
                .accessibilityLabel("Habitat: \(pet.scene)")
        }
        .overlay(alignment: .bottomLeading) {
            if act != nil {
                Label("Tap to pet", systemImage: "hand.tap")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color(red: 0.19, green: 0.23, blue: 0.20))
                    .padding(.horizontal, 9).padding(.vertical, 5)
                    .background(Color(red: 1, green: 0.98, blue: 0.92).opacity(0.90), in: Capsule())
                    .padding(12)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if let find = pet.lastExpeditionFind {
                SpecimenBadge(find: find)
                    .frame(width: 45, height: 43)
                    .padding(12)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("On display: \(find.name)")
                .accessibilityIdentifier("homeKeepsake")
                .allowsHitTesting(false)
            }
        }
        .frame(minHeight: 230)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(.white.opacity(0.33), lineWidth: 1)
            .allowsHitTesting(false))
        .onAppear { visible = true }
        .onDisappear { visible = false }
    }
}

private struct PebbleTouchStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.965 : 1)
            .brightness(configuration.isPressed ? 0.035 : 0)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: configuration.isPressed)
    }
}

struct RootView: View {
    @EnvironmentObject var store: PetStore
    var body: some View {
        TabView {
            HomeView().tabItem { Label("My Pal",systemImage:"heart.fill") }
            GamesView().tabItem { Label("Play",systemImage:"gamecontroller.fill") }
            CustomizeView().tabItem { Label("Style",systemImage:"paintpalette.fill") }
            JournalView().tabItem { Label("Journal",systemImage:"book.fill") }
        }.tint(FieldGuide.moss)
    }
}
struct HomeView: View {
    @EnvironmentObject var store: PetStore
    @State private var snacks = false
    @State private var rename = false
    @State private var draft = ""
    @State private var reset = false
    @State private var showVitals = false
    @State private var showExpeditions = false
    @State private var showHelp = false
    @Environment(\.dynamicTypeSize) private var typeSize
    var p: Pet { store.pet }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            fieldNotesLabel
                            Spacer(minLength: 8)
                            Button { showHelp = true } label: {
                                Label("How to play", systemImage: "questionmark.circle")
                                    .font(.subheadline.weight(.medium))
                                    .frame(minHeight: 44)
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(FieldGuide.moss)
                            .accessibilityIdentifier("homeHelp")
                        }
                        Text(p.name).font(.system(.largeTitle, design: .serif, weight: .bold))
                            .accessibilityAddTraits(.isHeader)
                        Text("Level \(p.level) · \(p.age) days together")
                            .foregroundStyle(.secondary)
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        HabitatCard(pet: p, act: { store.act(.pet) }, reaction: store.reaction)
                        HStack(alignment: .top, spacing: 9) {
                            Image(systemName: p.sleeping ? "moon.stars.fill" : "quote.opening")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(FieldGuide.moss)
                                .padding(.top, 4)
                                .accessibilityHidden(true)
                            Group {
                                if typeSize.isAccessibilitySize {
                                    Text(store.message).fixedSize(horizontal: false, vertical: true)
                                } else {
                                    Text(store.message).lineLimit(2, reservesSpace: true)
                                }
                            }
                            .font(.system(.body, design: .serif))
                            .accessibilityIdentifier("petMessage")
                        }
                        .padding(.horizontal, 12)
                        .padding(.bottom, 5)
                    }
                    .padding(9)
                    .background(FieldGuide.panel())
                    outingButton
                    VStack(alignment: .leading, spacing: 10) {
                        FieldGuide.label("Spend time together")
                        Text(careSuggestion).font(.subheadline).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        LazyVGrid(columns: careColumns, spacing: 9) {
                            ForEach(Care.allCases, id: \.self) { action in
                                Button {
                                    if action == .feed { snacks = true } else { store.act(action) }
                                } label: {
                                    careTile(action)
                                }
                                .buttonStyle(PebbleTouchStyle())
                                .disabled(p.sleeping && action != .sleep && action != .pet)
                                .opacity(p.sleeping && action != .sleep && action != .pet ? 0.48 : 1)
                                .accessibilityIdentifier("care\(action.rawValue)")
                            }
                        }
                    }
                    DisclosureGroup(isExpanded: $showVitals) {
                        VStack(spacing: 11) {
                            stat("Happiness", "face.smiling", p.happiness, .orange)
                            stat("Fullness", "fork.knife", p.fullness, .green)
                            stat("Energy", "bolt.fill", p.energy, .blue)
                            stat("Cleanliness", "sparkles", p.cleanliness, .purple)
                            stat("Bond", "heart.fill", p.bond, .pink)
                            ProgressView(value: Double(p.xp), total: Double(p.neededXP)) {
                                Text("\(p.xp) / \(p.neededXP) XP")
                            }
                            Text("\(p.streak) day streak").font(.subheadline).foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }.padding(.top, 12)
                    } label: {
                        Label("How your pal is doing", systemImage: "heart.text.clipboard")
                            .font(.system(.headline, design: .serif))
                    }
                    .padding(15)
                    .background(FieldGuide.panel(18))
                    .accessibilityIdentifier("petVitals")
                    if store.storageError {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Save unavailable. Existing files are preserved.", systemImage: "exclamationmark.triangle")
                                .foregroundStyle(.red)
                            Button("Retry save") { store.save() }.buttonStyle(.bordered)
                        }.padding(14).frame(maxWidth: .infinity, alignment: .leading)
                            .background(FieldGuide.panel(18))
                    }
                    if store.recoveredSave {
                        Label("Recovered your pal from the previous saved copy.", systemImage: "arrow.counterclockwise")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }.padding(16).frame(maxWidth: 610)
                    .frame(maxWidth: .infinity)
            }.background(FieldGuide.paper.ignoresSafeArea()).navigationTitle("Pebble Pal").navigationBarTitleDisplayMode(.inline)
                .navigationDestination(isPresented: $showExpeditions) { ExpeditionView() }
                .toolbar {
                    ToolbarItem(placement:.topBarLeading) { Button("Rename") { draft = p.name; rename = true } }
                    ToolbarItem(placement:.topBarTrailing) {
                        Menu {
                            Button(store.sound ? "Turn sound effects off" : "Turn sound effects on") { store.toggleSounds() }
                            Button(store.music ? "Turn ambient music off" : "Turn ambient music on") { store.toggleMusic() }
                            ShareLink(item:"Meet \(p.name), my level \(p.level) Pebble Pal!")
                            Button("Reset pet",role:.destructive) { reset = true }
                        } label: { Image(systemName:"gearshape") }.accessibilityLabel("Settings")
                    }
                }
                .alert("Rename your pal",isPresented:$rename) {
                    TextField("Name",text:$draft)
                    Button("Save") { let n = draft.trimmingCharacters(in:.whitespacesAndNewlines); if !n.isEmpty { store.pet.name = String(n.prefix(30)); store.save() } }
                    Button("Cancel",role:.cancel) {}
                }
                .confirmationDialog("Start over? This erases your pet's progress.",isPresented:$reset,titleVisibility:.visible) {
                    Button("Reset pet",role:.destructive) { store.reset() }
                }
                .sheet(isPresented: $showHelp) { howToPlay }
                .sheet(isPresented:$snacks) {
                    NavigationStack {
                        List(Snack.all) { snack in
                            Button { store.act(.feed,snack:snack); snacks = false } label: {
                                HStack { Text(snack.id); Spacer(); Text(p.level >= snack.level ? "+\(snack.fullness) fullness" : "Level \(snack.level)").foregroundStyle(.secondary) }
                            }.disabled(p.level < snack.level)
                        }.navigationTitle("Choose a snack").toolbar { ToolbarItem(placement:.cancellationAction) { Button("Cancel") { snacks = false } } }
                    }.presentationDetents([.medium,.large])
                }

        }
    }
    private func careTile(_ action: Care) -> some View {
        let color: Color = switch action {
        case .feed: Color(red: 0.58, green: 0.35, blue: 0.17)
        case .pet: Color(red: 0.57, green: 0.26, blue: 0.39)
        case .polish: Color(red: 0.30, green: 0.42, blue: 0.31)
        case .sleep: Color(red: 0.35, green: 0.35, blue: 0.60)
        case .talk: Color(red: 0.23, green: 0.42, blue: 0.55)
        case .walk: FieldGuide.moss
        case .music: Color(red: 0.58, green: 0.30, blue: 0.20)
        }
        let label = action == .sleep && p.sleeping ? "Wake" : action == .music ? "Tune" : action.rawValue
        return HStack(spacing: 6) {
            Image(systemName: action.icon)
                .font(.system(size: 13, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .frame(width: 24, height: 26)
                .foregroundStyle(color)
                .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                .accessibilityHidden(true)
            Text(label)
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 46, alignment: .leading)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(FieldGuide.panel(15))
        .accessibilityLabel(action == .music ? "Play a tune" : label)
    }

    private var careColumns: [GridItem] {
        typeSize.isAccessibilitySize
            ? [GridItem(.flexible())]
            : [GridItem(.adaptive(minimum: 105), spacing: 9)]
    }
    @ViewBuilder private var fieldNotesLabel: some View {
        let label = Text("FIELD NOTES").font(.caption.weight(.semibold)).tracking(2)
            .foregroundStyle(.secondary)
#if DEBUG
        label.accessibilityIdentifier("fieldNotesTitle")
            .contentShape(Rectangle())
            .simultaneousGesture(LongPressGesture(minimumDuration: 3.2).onEnded { _ in
                store.toggleUnlockedVisit()
            })
#else
        label.accessibilityHidden(true)
#endif
    }

    private var howToPlay: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 23) {
                    helpStep("1. Say hello", "hand.tap",
                             "Tap your pal, offer a snack, or try Polish. Care in any order, whenever you feel like it.")
                    helpStep("2. Bring something home", "leaf.fill",
                             "Start your first outing from Home. Spend supplies on a detour or keep them for later. Use Hint if you’re unsure. There’s no timer.")
                    helpStep("3. Make it yours", "shippingbox",
                             "Finish or head home to put your finds in the field cabinet. Your newest keepsake appears beside your pal. Try a different path next time.")
                    helpStep("Stay a little longer", "heart.fill",
                             "Play has quick games. Style changes your pal and its home. Journal keeps your memories. It’s fine to take a break.")
                    helpStep("Listen in", "music.note",
                             "Tap Tune to play music for your pal. The separate ambient soundtrack is optional in Settings.")
                }
                .padding(22)
                .frame(maxWidth: 580, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle("How to play")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { showHelp = false } }
            }
        }
    }

    private func helpStep(_ title: String, _ symbol: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: symbol)
                .font(.system(.title3, design: .serif, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            Text(detail).fixedSize(horizontal: false, vertical: true)
        }
    }

    private var careSuggestion: String {
        if p.sleeping { return "Your pal is napping. Let it rest, or tap Wake." }
        if p.energy < 25 { return "A little low on energy. Try a nap." }
        if p.fullness < 35 { return "A snack would go down well." }
        if p.cleanliness < 38 { return "Try Polish to bring out the shine." }
        if p.interactions == 0 { return "Tap your pal to say hello, or choose a care action. There’s no wrong order." }
        return "Feed, polish, play, or just hang out. There’s no daily checklist."
    }

    private var outingButton: some View {
        let trip = p.expeditions?.active
        let first = trip == nil && p.expeditions?.report == nil && (p.expeditions?.finds.isEmpty ?? true)
        let hasFinds = !(p.expeditions?.finds.isEmpty ?? true)
        let allFound = p.expeditions?.finds.count == ExpeditionFind.allCases.count
        let title = trip != nil ? "Continue your outing"
            : allFound ? "Revisit a favorite trail"
            : hasFinds ? "Find another keepsake" : "Find your first keepsake"
        let hint = trip.map { "Back to \($0.trail.title)" }
            ?? (first ? "Take a short walk along Willow Creek"
                : hasFinds ? "Try a different trail or take a new path" : "Choose a trail and bring a find home")
        return Button {
            if first, store.pet.startExpedition(.creek) {
                store.message = "Off to Willow Creek!"
                store.save()
            }
            showExpeditions = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: trip == nil ? "leaf.fill" : "map.fill")
                    .font(.title3)
                    .frame(width: 40, height: 40)
                    .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(.headline, design: .serif))
                    Text(hint).font(.subheadline).opacity(0.88)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 2)
                Image(systemName: "chevron.right").font(.caption.weight(.semibold))
                    .accessibilityHidden(true)
            }
            .padding(13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(.white)
            .background(FieldGuide.moss, in: RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("homeOuting")
        .accessibilityLabel(title)
        .accessibilityHint(hint)
    }

    private func stat(_ title: String, _ icon: String, _ value: Double, _ color: Color) -> some View {
        VStack(spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Label(title, systemImage: icon).font(.subheadline)
                Spacer(minLength: 8)
                Text("\(Int(value)) / 100").monospacedDigit().font(.caption)
            }
            ProgressView(value: value, total: 100).tint(color).accessibilityHidden(true)
        }.accessibilityElement(children: .combine)
    }
}
struct GamesView: View {
    @EnvironmentObject var store: PetStore
    @State private var result = "Choose your move."
    @State private var cards = Array(0..<6).flatMap { [$0,$0] }.shuffled()
    @State private var revealed: [Int] = []
    @State private var matched: Set<Int> = []
    @State private var locked = false
    @State private var round = UUID()

    @Environment(\.dynamicTypeSize) private var typeSize
    let moves = ["Rock", "Paper", "Scissors"]
    private let moveSymbols = ["mountain.2.fill", "doc.fill", "scissors"]
    private let gems = ["💎", "🔮", "⭐", "🌙", "🟢", "🟣"]
    private let gemNames = ["diamond", "crystal", "star", "moon", "green stone", "purple stone"]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 5) {
                        FieldGuide.label("Games with your pal")
                        Text("A quick hand, or a little treasure hunt. No timer to beat.")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }.padding(.vertical, 5)
                }
                Section {
                    NavigationLink(destination: ExpeditionView()) {
                        VStack(alignment: .leading, spacing: 5) {
                            Label("Expeditions", systemImage: "map.fill")
                                .font(.system(.title3, design: .serif, weight: .semibold))
                            Text("Pick a trail together and bring home something worth keeping.")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 5)
                    }
                    .accessibilityIdentifier("openExpeditions")
                }
                Section("Rock, paper, scissors") {
                    Text(result).font(.system(.body, design: .serif))
                        .accessibilityIdentifier("gameResult")
                    if typeSize.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: 8) { moveButtons }
                    } else {
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 7) { moveButtons }
                            VStack(alignment: .leading, spacing: 8) { moveButtons }
                        }
                    }
                    Text("Wins: \(store.pet.wins) · Games: \(store.pet.games)")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Section("Gem match") {
                    Text("\(matched.count / 2) of \(cards.count / 2) pairs found")
                        .font(.subheadline.weight(.semibold))
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                        ForEach(cards.indices, id: \.self) { i in
                            let paired = matched.contains(i)
                            let visible = paired || revealed.contains(i)
                            Button { flip(i) } label: {
                                Group {
                                    if visible { Text(gems[cards[i]]).font(.title) } else {
                                        Image(systemName: "diamond").font(.title3.weight(.light))
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .frame(maxWidth: .infinity, minHeight: 57)
                                .background(FieldGuide.panel(12))
                                .overlay(alignment: .topTrailing) {
                                    if paired {
                                        Image(systemName: "checkmark.circle.fill").font(.caption2)
                                            .foregroundStyle(.secondary).padding(5)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .disabled(locked || visible || paused)
                            .accessibilityLabel(visible ? "\(gemNames[cards[i]])\(paired ? ", matched" : "")" : "Hidden card \(i + 1)")
                        }
                    }
                    if matched.count == cards.count {
                        Label("All pairs found!", systemImage: "checkmark.seal.fill")
                    }
                    Button("New game") { round = UUID(); cards.shuffle(); revealed = []; matched = []; locked = false }
                }
                if paused { Text("Your pal needs a rest before playing.").foregroundStyle(.secondary) }
            }.navigationTitle("Play")
        }
    }

    private var paused: Bool { store.pet.sleeping || store.pet.energy < 10 }

    @ViewBuilder private var moveButtons: some View {
        ForEach(moves.indices, id: \.self) { i in
            Button { rps(i) } label: {
                Label(moves[i], systemImage: moveSymbols[i])
                    .font(.subheadline.weight(.semibold)).padding(.vertical, 4)
            }.buttonStyle(.bordered).disabled(paused)
        }
    }
    func rps(_ i:Int) {
        let j = Int.random(in:0..<3), win = (i+2)%3 == j
        if store.pet.play(win:win) {
            result = "You: \(moves[i]) · Pal: \(moves[j]). " + (i == j ? "Draw!" : win ? "You win!" : "Pal wins!")
            store.playCue(win ? .discovery : .play)
            store.save()
        }
    }
    func flip(_ i:Int) {
        revealed.append(i)
        guard revealed.count == 2 else { return }
        let a = revealed[0], b = revealed[1]
        if cards[a] == cards[b] {
            matched.formUnion([a,b]); revealed = []
            if matched.count == cards.count {
                if store.pet.play(win: true) { store.playCue(.discovery) }
                store.save()
            }
        } else {
            locked=true; let token = round
            DispatchQueue.main.asyncAfter(deadline:.now()+0.7) { guard token == round else { return }; revealed=[]; locked=false }
        }
    }
}
struct CustomizeView: View {
    @EnvironmentObject var store: PetStore
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var quietMotion
    private let skins = [("Granite",1),("Marble",1),("Obsidian",3),("Jade",5),("Rose Quartz",7),("Gold",14),("Crystal",18)]
    private let hats = [("None",1),("Top Hat",1),("Bow",1),("Shades",2),("Crown",3),("Flower",4)]
    private let scenes = [("Meadow",1),("Beach",5),("Space",8)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 7) {
                        HabitatCard(pet: store.pet)
                            .id(store.pet.scene)
                            .transition(.opacity)
                        Text("Make it feel like home")
                            .font(.system(.title3, design: .serif, weight: .semibold))
                            .padding(.horizontal, 10)
                    }
                    .padding(8)
                    .background(FieldGuide.panel())
                    section("Accessories", hats, store.pet.accessory) {
                        store.pet.accessory = $0
                    }
                    section("Stone", skins, store.pet.skin) {
                        store.pet.skin = $0
                    }
                    section("Habitat", scenes, store.pet.scene) {
                        store.pet.scene = $0
                    }
                }
                .padding(16)
                .frame(maxWidth: 610)
                .frame(maxWidth: .infinity)
            }
            .background(FieldGuide.paper.ignoresSafeArea())
            .navigationTitle("Style")
        }
    }

    private var columns: [GridItem] {
        typeSize.isAccessibilitySize ? [GridItem(.flexible())]
            : [GridItem(.adaptive(minimum: 94), spacing: 9)]
    }

    private func section(_ title: String, _ items: [(String, Int)], _ current: String,
                         _ choose: @escaping (String) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            FieldGuide.label(title)
            LazyVGrid(columns: columns, spacing: 9) {
                ForEach(items, id: \.0) { item in
                    let selected = item.0 == current
                    let locked = store.pet.level < item.1
                    Button {
                        guard !selected else { return }
                        withAnimation(quietMotion ? nil : .easeInOut(duration: 0.24)) {
                            choose(item.0)
                        }
                        store.save()
                    } label: {
                        VStack(spacing: 5) {
                            swatch(item.0, title: title)
                                .frame(height: 32)
                                .accessibilityHidden(true)
                            Text(item.0)
                                .font(.subheadline.weight(.semibold))
                                .fixedSize(horizontal: false, vertical: true)
                            Group {
                                if selected { Label("Selected", systemImage: "checkmark.circle.fill") }
                                else if locked { Label("Level \(item.1)", systemImage: "lock") }
                                else { Text("Available") }
                            }
                            .font(.caption2)
                            .foregroundStyle(selected ? FieldGuide.moss : .secondary)
                            .accessibilityHidden(true)
                        }
                        .padding(.horizontal, 5)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, minHeight: 94)
                        .background(FieldGuide.panel(15))
                        .overlay(RoundedRectangle(cornerRadius: 15)
                            .strokeBorder(FieldGuide.moss.opacity(selected ? 0.65 : 0), lineWidth: 1.4))
                    }
                    .buttonStyle(PebbleTouchStyle())
                    .foregroundStyle(.primary)
                    .disabled(locked)
                    .opacity(locked ? 0.65 : 1)
                    .accessibilityIdentifier("styleOption-\(item.0)")
                    .accessibilityLabel(item.0)
                    .accessibilityValue(selected ? "Selected" : locked ? "Unlocks at level \(item.1)" : "Available")
                }
            }
        }
    }

    @ViewBuilder private func swatch(_ item: String, title: String) -> some View {
        if title == "Accessories", let style = PalAccessoryStyle(rawValue: item) {
            PalAccessoryArtwork(style: style).frame(width: 59, height: 31)
        } else if title == "Accessories" {
            Image(systemName: "circle.dashed").font(.title2).foregroundStyle(.secondary)
        } else if title == "Habitat", let habitat = Habitat(rawValue: item) {
            HabitatIllustration(habitat: habitat)
                .frame(width: 54, height: 32)
                .clipShape(RoundedRectangle(cornerRadius: 9))
        } else {
            let shades: [String: Color] = [
                "Granite": .gray, "Marble": .init(red: 0.79, green: 0.76, blue: 0.69),
                "Obsidian": .init(red: 0.27, green: 0.33, blue: 0.43),
                "Jade": .init(red: 0.29, green: 0.59, blue: 0.45),
                "Rose Quartz": .pink, "Gold": .orange, "Crystal": .cyan
            ]
            RockShape()
                .fill(LinearGradient(colors: [.white, shades[item] ?? .gray, .black.opacity(0.62)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 43, height: 32)
        }
    }
}

struct JournalView: View {
    @EnvironmentObject var store: PetStore
    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("A life in little moments")
                            .font(.system(.title2, design: .serif, weight: .semibold))
                            .accessibilityAddTraits(.isHeader)
                        Text("A record of the days you and \(store.pet.name) have spent together.")
                            .foregroundStyle(.secondary)
                    }.padding(.vertical, 6)
                }
                Section("Trophies") {
                    if store.pet.trophies.isEmpty { Text("Care for your pal to collect trophies.").foregroundStyle(.secondary) }
                    ForEach(store.pet.trophies,id:\.self) { Label($0,systemImage:"trophy.fill").foregroundStyle(.primary) }
                }
                Section("Today's companion") { LabeledContent("Level",value:String(store.pet.level)); LabeledContent("Interactions",value:String(store.pet.interactions)); LabeledContent("Streak",value:"\(store.pet.streak) days") }
                Section("Memories") {
                    if store.pet.journal.isEmpty { Text("Your adventure starts here.") }
                    ForEach(store.pet.journal) { e in VStack(alignment:.leading) { Text(e.text); Text(e.date,format:.dateTime.month().day().hour().minute()).font(.caption).foregroundStyle(.secondary) } }
                }
            }.navigationTitle("Journal")
        }
    }
}

/// Original fitted ornaments, stored by the same names as v1.
private enum PalAccessoryStyle: String {
    case topHat = "Top Hat", bow = "Bow", crown = "Crown", shades = "Shades", flower = "Flower"

    var x: CGFloat {
        switch self { case .bow: 38; case .flower: 57; default: 0 }
    }
    var y: CGFloat {
        switch self { case .topHat: -62; case .crown: -60; case .bow: -45; case .shades: -4; case .flower: -41 }
    }
    var width: CGFloat {
        switch self { case .topHat: 85; case .crown: 78; case .bow: 53; case .shades: 99; case .flower: 46 }
    }
    var height: CGFloat {
        switch self { case .topHat: 49; case .crown: 41; case .bow: 32; case .shades: 33; case .flower: 42 }
    }
}

private struct PalAccessoryArtwork: View {
    let style: PalAccessoryStyle

    var body: some View {
        Canvas { ctx, size in
            let w = size.width / 100, h = size.height / 50
            func ink(_ r: Double, _ g: Double, _ b: Double) -> Color { .init(red: r, green: g, blue: b) }
            func point(_ x: Double, _ y: Double) -> CGPoint { .init(x: x * w, y: y * h) }
            func rect(_ x: Double, _ y: Double, _ dx: Double, _ dy: Double) -> CGRect {
                .init(x: x * w, y: y * h, width: dx * w, height: dy * h)
            }
            func dot(_ x: Double, _ y: Double, _ dx: Double, _ dy: Double, _ color: Color) {
                ctx.fill(Path(ellipseIn: rect(x, y, dx, dy)), with: .color(color))
            }
            func poly(_ p: [(Double, Double)], _ color: Color, edge: Color? = nil) {
                var path = Path()
                path.addLines(p.map { point($0.0, $0.1) })
                path.closeSubpath()
                ctx.fill(path, with: .color(color))
                if let edge {
                    ctx.stroke(path, with: .color(edge), style: StrokeStyle(lineWidth: 1, lineJoin: .round))
                }
            }
            func line(_ p: [(Double, Double)], _ color: Color, _ width: CGFloat = 1.3) {
                var path = Path()
                path.addLines(p.map { point($0.0, $0.1) })
                ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }

            switch style {
            case .topHat:
                let navy = ink(0.19, 0.26, 0.30)
                let outline = ink(0.10, 0.15, 0.17)
                let brim = Path(roundedRect: rect(7, 38, 86, 9), cornerRadius: 4)
                ctx.fill(brim, with: .color(outline))
                poly([(23, 39), (18, 8), (82, 8), (77, 39)], navy, edge: outline)
                poly([(24, 28), (78, 28), (77, 39), (23, 39)], ink(0.46, 0.24, 0.25))
                dot(18, 4, 64, 9, ink(0.26, 0.34, 0.36))
                line([(23, 10), (27, 26)], .white.opacity(0.32))
                ctx.fill(Path(roundedRect: rect(67, 30, 11, 8), cornerRadius: 2), with: .color(ink(0.89, 0.74, 0.4)))
                ctx.fill(Path(roundedRect: rect(69, 32, 7, 4), cornerRadius: 1), with: .color(ink(0.46, 0.24, 0.25)))
                line([(13, 41), (86, 41)], .white.opacity(0.18))
            case .crown:
                let gold = ink(0.94, 0.71, 0.30), edge = ink(0.48, 0.33, 0.14)
                poly([(14, 42), (9, 12), (30, 24), (49, 7), (70, 24), (91, 12), (85, 42)],
                     gold, edge: edge)
                poly([(15, 40), (84, 40), (83, 47), (17, 47)], ink(0.65, 0.43, 0.20))
                for (x, y) in [(9.0, 12.0), (49, 7), (91, 12)] {
                    dot(x - 4, y - 4, 8, 8, ink(1.0, 0.86, 0.50))
                }
                poly([(50, 22), (57, 29), (50, 37), (43, 29)], ink(0.24, 0.55, 0.51))
                line([(49, 25), (46, 29), (49, 33)], .white.opacity(0.54), 1)
                dot(28, 29, 5, 6, ink(0.59, 0.24, 0.28))
                dot(67, 29, 5, 6, ink(0.59, 0.24, 0.28))
            case .bow:
                let scarlet = ink(0.69, 0.34, 0.39), lineInk = ink(0.41, 0.19, 0.22)
                poly([(49, 22), (8, 9), (5, 36), (35, 34), (48, 27),
                      (63, 35), (95, 38), (91, 8), (52, 21)], scarlet, edge: lineInk)
                poly([(44, 27), (26, 44), (45, 40), (49, 30), (55, 30), (66, 44),
                      (72, 41), (56, 24)], ink(0.70, 0.38, 0.43), edge: lineInk)
                line([(15, 14), (37, 22), (19, 28)], .white.opacity(0.34))
                line([(86, 15), (63, 23), (82, 30)], .white.opacity(0.34))
                dot(40, 18, 21, 15, ink(0.84, 0.48, 0.53))
            case .shades:
                let dark = ink(0.10, 0.17, 0.20)
                line([(1, 17), (13, 18), (48, 22), (52, 22), (90, 18), (99, 17)], dark, 2.5)
                for x in [5.0, 54.0] {
                    let rim = Path(roundedRect: rect(x, 10, 41, 33), cornerRadius: 6)
                    ctx.fill(rim, with: .color(dark))
                    let lens = Path(roundedRect: rect(x + 4, 14, 33, 24), cornerRadius: 5)
                    ctx.fill(lens, with: .linearGradient(Gradient(colors: [ink(0.36, 0.51, 0.55), dark]),
                                                         startPoint: point(x, 13), endPoint: point(x + 37, 39)))
                    line([(x + 9, 24), (x + 20, 17)], .white.opacity(0.50), 1.25)
                }
            case .flower:
                line([(60, 42), (54, 31), (51, 24)], ink(0.27, 0.48, 0.31), 2)
                poly([(56, 35), (79, 25), (73, 38), (59, 40)], ink(0.42, 0.62, 0.37))
                poly([(57, 35), (30, 36), (42, 43), (60, 40)], ink(0.32, 0.54, 0.33))
                for i in 0..<6 {
                    let a = Double(i) * .pi / 3
                    dot(49 + cos(a) * 18 - 13, 20 + sin(a) * 11 - 8, 26, 16,
                        i.isMultiple(of: 2) ? ink(0.98, 0.73, 0.73) : ink(0.94, 0.59, 0.64))
                }
                dot(39, 14, 20, 12, ink(0.83, 0.58, 0.29))
                dot(44, 16, 7, 4, ink(1.0, 0.83, 0.49))
            }
        }
        .accessibilityHidden(true)
    }
}
