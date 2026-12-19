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
        message = pet.expeditions?.active?.narrative ?? pet.expeditions?.active?.nextStop.map { "We’re still at \($0.name). Ready to explore?" } ?? pet.greeting()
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
        pet.advance()
        let before = pet.counts[care.rawValue, default: 0]
        let accepted = pet.canCare(care, snack: snack)
        message = pet.care(care, snack: snack)
        if accepted {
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
            playCue(cue, variant: before)
        }
        save()
    }
    func beginOuting(_ trail: ExpeditionTrail) {
        guard pet.startExpedition(trail) else { return }
        message = pet.expeditions?.active?.narrative ?? "Off to \(trail.title)! Let's explore together."
        playCue(.trail)
        save()
    }
    func chooseOuting(_ choice: ExpeditionChoice, run: ExpeditionRun) {
        let known = choice.find.map { pet.expeditions?.finds.contains($0) == true } ?? false
        guard pet.takeExpeditionChoice(choice.id, runID: run.id, stopIndex: run.stopIndex) else { return }
        reactionSequence &+= 1
        reaction = PalReaction(sequence: reactionSequence, care: .walk)
        if let next = pet.expeditions?.active {
            message = next.narrative ?? "On we go, together."
            playCue(choice.find != nil && !known ? .discovery : .walk, variant: next.stopIndex)
        } else if let report = pet.expeditions?.report {
            message = report.newFinds.isEmpty ? "Home from \(run.trail.title). What a lovely day!" : "We brought home something special!"
            playCue(report.newFinds.isEmpty ? .trail : .keepsake)
        }
        save()
    }
    func endOuting(_ run: ExpeditionRun) {
        guard pet.returnFromExpedition(runID: run.id) else { return }
        let found = pet.expeditions?.report?.newFinds.isEmpty == false
        message = found ? "Home again, with a little treasure." : "Home again. Glad we went together."
        playCue(found ? .keepsake : .trail)
        save()
    }
    func playCue(_ cue: PebbleAudio.Cue, variant: Int = 0) {
        if sound { PebbleAudio.shared.play(cue, variant: variant) }
    }
    func updateHabitatSound() {
        PebbleAudio.shared.selectHabitat(pet.scene)
    }
    func toggleSounds() {
        objectWillChange.send()
        sound.toggle()
        if !sound { PebbleAudio.shared.stopEffects() }
    }
    func toggleMusic() {
        objectWillChange.send()
        music.toggle()
        updateHabitatSound()
        PebbleAudio.shared.setMusic(music)
    }
    func updateAudio(active: Bool) {
        if active {
            PebbleAudio.shared.resume()
            updateHabitatSound()
            PebbleAudio.shared.setMusic(music)
        } else {
            PebbleAudio.shared.suspend()
        }
    }
    func tick() { pet.advance(); save() }
    func visit() {
        let previous = pet.lastVisit
        let welcome = pet.greeting()
        pet.visit()
        if pet.lastVisit != previous { message = welcome }
        save()
    }
#if DEBUG
    func toggleUnlockedVisit() {
        if let original = savedPlaySession {
            pet = original.pet
            message = original.message
            savedPlaySession = nil
            updateHabitatSound()
            return
        }
        savedPlaySession = (pet, message)
        pet = pet.unlockedPlayCopy()
        message = "A little magic. Everything is unlocked for this visit."
    }
#endif
    func reset() {
        guard !pet.sleeping else { return }
#if DEBUG
        if savedPlaySession != nil {
            toggleUnlockedVisit()
            return
        }
#endif
        do {
            try PetPersistence.reset(at: url)
            pet = Pet(); message = "Hello, friend!"
            updateHabitatSound()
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
                    let amplitude: CGFloat = h * (habitat == .beach ? 0.046 : (i == 0 ? 0.135 : 0.075))
                    var ridge = Path()
                    ridge.move(to: CGPoint(x: 0, y: y))
                    ridge.addCurve(to: CGPoint(x: w, y: y + CGFloat(i * 4)),
                                   control1: CGPoint(x: w * 0.26, y: y - amplitude),
                                   control2: CGPoint(x: w * 0.66, y: y + amplitude * (i == 0 ? 0.25 : 0.85)))
                    ridge.addLine(to: CGPoint(x: w, y: h))
                    ridge.addLine(to: CGPoint(x: 0, y: h))
                    ridge.closeSubpath()
                    context.fill(ridge, with: .linearGradient(Gradient(colors: [color, color.opacity(0.69)]),
                                                               startPoint: CGPoint(x: w * 0.43, y: y),
                                                               endPoint: CGPoint(x: w * 0.50, y: h)))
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
            RadialGradient(colors: [.clear, .black.opacity(0.13)],
                           center: UnitPoint(x: 0.5, y: 0.60), startRadius: 59, endRadius: 275)
        }.accessibilityHidden(true)
    }
}

struct RockView: View {
    let pet: Pet
    var animated = false
    var reaction: PalReaction? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @State private var visible = false
    @State private var inViewport = true
    @State private var idleSince = Date()
    @State private var motion: PortraitMotion?
    @State private var sleepChange: PortraitSleepChange?

    private var moves: Bool { animated && visible && inViewport && !reduceMotion && phase == .active }

    var body: some View {
        GeometryReader { proxy in
            let scale = min(1.1, max(0.72, min(proxy.size.width / 200, proxy.size.height / 160)))
            if moves {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { frame in
                    portrait(at: frame.date, moving: true)
                        .scaleEffect(scale)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else {
                portrait(at: idleSince, moving: false)
                    .scaleEffect(scale)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(height: 161)
        .onAppear {
            idleSince = Date()
            visible = true
        }
        .onDisappear {
            visible = false
            motion = nil
            sleepChange = nil
        }
        .onGeometryChange(for: Bool.self) { geometry in
            guard let viewport = geometry.bounds(of: .scrollView), viewport.height > 0 else { return true }
            let card = geometry.frame(in: .scrollView)
            return CGRect(origin: .zero, size: viewport.size).intersection(card).height >= 35
        } action: { inViewport = $0 }
        .onChange(of: moves) { _, active in
            if active { idleSince = Date() }
            else { motion = nil; sleepChange = nil }
        }
        .onChange(of: reaction?.sequence) { _, _ in
            guard moves, let reaction, !pet.sleeping || reaction.care == .sleep || reaction.care == .pet else { return }
            let now = Date()
            // A second tap begins at the pose already being drawn, not at rest.
            motion = PortraitMotion(care: reaction.care, sleeping: pet.sleeping,
                                    start: now, from: motion?.sample(at: now) ?? .rest)
        }
        .onChange(of: pet.sleeping) { old, value in
            guard moves else { return }
            let now = Date()
            sleepChange = PortraitSleepChange(start: now, from: sleepChange?.sample(at: now) ?? (old ? 1 : 0),
                                             to: value ? 1 : 0)
        }
        .accessibilityHidden(true)
    }

    private func portrait(at date: Date, moving: Bool) -> some View {
        let asleep = moving ? (sleepChange?.sample(at: date) ?? (pet.sleeping ? 1.0 : 0.0))
                            : (pet.sleeping ? 1.0 : 0.0)
        let seconds = max(0, date.timeIntervalSince(idleSince))
        let breath = moving ? (0.5 - 0.5 * cos(seconds * 1.55)) * 0.014 : 0
        let blinkPhase = seconds.truncatingRemainder(dividingBy: 5.15)
        let blink = moving && blinkPhase > 4.72 && blinkPhase < 4.98
            ? pow(sin((blinkPhase - 4.72) / 0.26 * .pi), 2) : 0
        let pose = moving ? (motion?.sample(at: date) ?? .rest) : .rest
        let openness = max(0, (1 - asleep) * (1 - blink) * pose.eyes)
        let smile = 1.5 + (7.0 * (pet.happiness / 100) - 4 + pose.smile) * (1 - asleep)
        let lift = max(0, pose.lift)
        return ZStack {
            // Separate contact and soft occlusion shadows stay in the scene's
            // plane while the rock lifts or rolls.
            Ellipse()
                .fill(.black.opacity(0.22 - lift * 0.010))
                .frame(width: 144 + lift * 2.2, height: 14 + lift * 0.24)
                .blur(radius: 4 + lift * 0.32)
                .offset(x: 5 + pose.x * 0.70, y: 49)
            Ellipse()
                .fill(.black.opacity(max(0, 0.21 - lift * 0.036)))
                .frame(width: 104 * pose.wide, height: 6)
                .blur(radius: 2.2)
                .offset(x: 4 + pose.x * 0.9, y: 48)

            if pose.dust > 0 {
                HStack(spacing: 4) {
                    Ellipse().frame(width: 7, height: 3)
                    Ellipse().frame(width: 4, height: 2)
                }
                .foregroundStyle(.white.opacity(0.65 * pose.dust))
                .blur(radius: 0.7)
                .offset(x: pose.x - 56, y: 46 - pose.dust * 2)
            }

            ZStack {
                StoneSurface(skin: pet.skin)
                    .equatable()
                    .overlay {
                        if pose.gloss > 0 {
                            GeometryReader { proxy in
                                Capsule()
                                    .fill(LinearGradient(colors: [.clear, .white.opacity(pose.gloss * 0.62), .clear],
                                                         startPoint: .leading, endPoint: .trailing))
                                    .frame(width: 43, height: 159)
                                    .rotationEffect(.degrees(22))
                                    .offset(x: proxy.size.width * pose.sweep - 20, y: -19)
                            }
                            .clipShape(RockShape())
                        }
                    }
                    .frame(width: 176, height: 112)
                PortraitFace(openness: openness, smile: smile, mouth: pose.mouth,
                             warmth: 0.34 + pose.warmth, sleepy: asleep)
                    .frame(width: 114, height: 67)
                    .offset(y: 4)
                if let accessory = PalAccessoryStyle(rawValue: pet.accessory) {
                    PalAccessoryArtwork(style: accessory)
                        .frame(width: accessory.width, height: accessory.height)
                        .offset(x: accessory.x, y: accessory.y + 4)
                }
            }
            .frame(width: 180, height: 112)
            .scaleEffect(x: pose.wide + asleep * 0.018,
                         y: pose.tall + breath - asleep * 0.022, anchor: .bottom)
            .rotationEffect(.degrees(pose.lean - asleep * 1.7), anchor: .bottom)
            .offset(x: pose.x, y: -pose.lift + asleep * 1.5)
        }
        .frame(width: 200, height: 160)
    }
}

private struct StoneSurface: View, Equatable {
    let skin: String

    private var pigment: Color {
        switch skin {
        case "Marble": .init(red: 0.76, green: 0.73, blue: 0.64)
        case "Obsidian": .init(red: 0.37, green: 0.42, blue: 0.48)
        case "Jade": .init(red: 0.38, green: 0.60, blue: 0.47)
        case "Rose Quartz": .init(red: 0.80, green: 0.52, blue: 0.60)
        case "Gold": .init(red: 0.80, green: 0.58, blue: 0.28)
        case "Crystal": .init(red: 0.44, green: 0.65, blue: 0.77)
        case "Amethyst": .init(red: 0.60, green: 0.42, blue: 0.68)
        case "Jasper": .init(red: 0.71, green: 0.38, blue: 0.30)
        case "Sea Glass": .init(red: 0.35, green: 0.70, blue: 0.65)
        case "Basalt": .init(red: 0.27, green: 0.30, blue: 0.32)
        default: .init(red: 0.55, green: 0.52, blue: 0.46)
        }
    }

    var body: some View {
        let shape = RockShape()
        shape.fill(LinearGradient(stops: [
            .init(color: Color(red: 0.92, green: 0.86, blue: 0.71), location: 0),
            .init(color: pigment, location: 0.56),
            .init(color: Color(red: 0.23, green: 0.22, blue: 0.24), location: 1)
        ], startPoint: .topLeading, endPoint: .bottomTrailing))
        .overlay {
            Canvas { context, size in
                let w = size.width, h = size.height
                for i in 0..<98 {
                    let x = CGFloat((i * 53 + 31) % 523) / 523 * w
                    let y = CGFloat((i * 23 + i * i * 7) % 487) / 487 * h
                    let r = CGFloat(2 + i % 5) / 4
                    let speck = Path(ellipseIn: CGRect(x: x, y: y, width: r * 1.8, height: r))
                    context.fill(speck, with: .color(i.isMultiple(of: 2) ? .white.opacity(0.28) : .black.opacity(0.18)))
                }
                for i in 0..<2 {
                    let y = h * (0.40 + CGFloat(i) * 0.13)
                    var grain = Path()
                    grain.move(to: CGPoint(x: w * 0.12, y: y + 7))
                    grain.addCurve(to: CGPoint(x: w * 0.88, y: y - 12),
                                   control1: CGPoint(x: w * 0.30, y: y - 9),
                                   control2: CGPoint(x: w * 0.67, y: y + 11))
                    context.stroke(grain, with: .color(.white.opacity(skin == "Marble" ? 0.28 : 0.095)),
                                   style: StrokeStyle(lineWidth: 1.15, lineCap: .round))
                }
            }
            .clipShape(shape)
        }
        .overlay(shape.stroke(.white.opacity(0.24), lineWidth: 0.8))
    }
}

private struct PortraitFace: View {
    let openness: Double
    let smile: Double
    let mouth: Double
    let warmth: Double
    let sleepy: Double

    var body: some View {
        Canvas { context, size in
            let ink = Color(red: 0.16, green: 0.14, blue: 0.13)
            let blush = Color(red: 0.85, green: 0.31, blue: 0.28)
            let w = size.width, h = size.height
            func ellipse(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> Path {
                Path(ellipseIn: CGRect(x: x, y: y, width: width, height: height))
            }
            for center in [w * 0.30, w * 0.70] {
                let y = h * 0.40 + sleepy * 2
                let eyeHeight = 2 + openness * 16
                let eye = ellipse(center - 5.7, y - eyeHeight / 2, 11.4, eyeHeight)
                context.fill(eye, with: .color(ink.opacity(min(1, openness * 7))))
                context.fill(ellipse(center - 3.1, y - eyeHeight * 0.27, 3, 3 * openness),
                             with: .color(.white.opacity(openness * 0.9)))
                var closed = Path()
                closed.move(to: CGPoint(x: center - 7, y: y))
                closed.addQuadCurve(to: CGPoint(x: center + 7, y: y),
                                    control: CGPoint(x: center, y: y + 4.7))
                context.stroke(closed, with: .color(ink.opacity(max(0, 1 - openness * 6))),
                               style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
            }
            for center in [w * 0.19, w * 0.81] {
                context.fill(ellipse(center - 6, h * 0.63 - 3, 12, 6),
                             with: .color(blush.opacity(warmth * (1 - sleepy * 0.50))))
            }
            let y = h * 0.72
            var mouthLine = Path()
            mouthLine.move(to: CGPoint(x: w / 2 - 8, y: y))
            mouthLine.addQuadCurve(to: CGPoint(x: w / 2 + 8, y: y),
                                   control: CGPoint(x: w / 2, y: y + smile * 1.65))
            context.stroke(mouthLine, with: .color(ink.opacity(1 - mouth)),
                           style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
            context.fill(ellipse(w / 2 - 5, y - 2, 10, 3 + mouth * 5), with: .color(ink.opacity(mouth)))
        }
    }
}

private struct PortraitPose {
    var x = 0.0, lift = 0.0, lean = 0.0, wide = 1.0, tall = 1.0
    var eyes = 1.0, smile = 0.0, mouth = 0.0, warmth = 0.0
    var gloss = 0.0, sweep = 0.0, dust = 0.0

    static let rest = Self()
    func mixing(with to: Self, by t: Double) -> Self {
        func blend(_ a: Double, _ b: Double) -> Double { a + (b - a) * t }
        return Self(x: blend(x, to.x), lift: blend(lift, to.lift), lean: blend(lean, to.lean),
                    wide: blend(wide, to.wide), tall: blend(tall, to.tall), eyes: blend(eyes, to.eyes),
                    smile: blend(smile, to.smile), mouth: blend(mouth, to.mouth),
                    warmth: blend(warmth, to.warmth), gloss: blend(gloss, to.gloss),
                    sweep: blend(sweep, to.sweep), dust: blend(dust, to.dust))
    }
}

private func portraitEase(_ fraction: Double) -> Double {
    let t = max(0, min(1, fraction))
    return t * t * (3 - 2 * t)
}

private struct PortraitSleepChange {
    let start: Date
    let from: Double
    let to: Double
    func sample(at date: Date) -> Double {
        from + (to - from) * portraitEase(date.timeIntervalSince(start) / 0.56)
    }
}

private struct PortraitMotion {
    let care: Care
    let sleeping: Bool
    let start: Date
    let from: PortraitPose

    func sample(at date: Date) -> PortraitPose {
        let elapsed = max(0, date.timeIntervalSince(start))
        guard elapsed < 0.98 else { return .rest }
        var lastTime = 0.0
        var last = from
        for (time, pose) in frames {
            if elapsed <= time {
                return last.mixing(with: pose, by: portraitEase((elapsed - lastTime) / (time - lastTime)))
            }
            lastTime = time
            last = pose
        }
        return .rest
    }

    private var frames: [(Double, PortraitPose)] {
        switch care {
        case .pet:
            [(0.12, .init(lift: -0.7, lean: -2, wide: 1.044, tall: 0.967, eyes: 0.45, warmth: 0.14)),
             (0.36, .init(lift: sleeping ? 0 : 3.8, lean: 2.5, wide: 0.982, tall: 1.034,
                          eyes: sleeping ? 0.3 : 0.74, smile: 3.4, warmth: 0.33)), (0.87, .rest)]
        case .feed:
            [(0.18, .init(x: -1, lean: -3, tall: 0.97, mouth: 0.94)),
             (0.39, .init(lean: 3.4, wide: 1.025, eyes: 0.69, smile: 3.2, mouth: 0.23, warmth: 0.24)),
             (0.54, .init(lean: 1.5, smile: 2, mouth: 0.52, warmth: 0.15)), (0.86, .rest)]
        case .polish:
            [(0.15, .init(lean: -3, gloss: 0.02, sweep: 0.02)),
             (0.45, .init(lean: 1.6, smile: 1, gloss: 0.86, sweep: 0.53)),
             (0.72, .init(lean: 0.4, gloss: 0.02, sweep: 1.08)), (0.91, .rest)]
        case .sleep:
            [(0.32, .init(lift: sleeping ? -2.0 : 3.7, lean: sleeping ? -2 : 1,
                          wide: sleeping ? 1.04 : 0.99, tall: sleeping ? 0.97 : 1.028,
                          eyes: sleeping ? 0.6 : 1.04)), (0.87, .rest)]
        case .talk:
            [(0.18, .init(x: 1, lean: -3.6, eyes: 0.9, mouth: 0.83)),
             (0.42, .init(x: 2, lean: -5, smile: 1.6, mouth: 0.28)),
             (0.59, .init(lean: -2.2, mouth: 0.48)), (0.86, .rest)]
        case .walk:
            [(0.14, .init(x: -4, lean: -4.5, wide: 1.043, tall: 0.96)),
             (0.38, .init(x: 9.0, lift: 7, lean: 5.5, wide: 0.98, tall: 1.04, smile: 1.5)),
             (0.56, .init(x: 9.0, lift: -0.8, lean: 2.8, wide: 1.04, tall: 0.96, dust: 0.68)),
             (0.77, .init(x: 1.4, lift: 1.3, lean: -1.5, dust: 0.18)), (0.95, .rest)]
        case .music:
            [(0.22, .init(x: -2.4, lift: 1, lean: -5.1, smile: 2.2, warmth: 0.10)),
             (0.53, .init(x: 2.6, lift: 2.6, lean: 4.8, smile: 2.2, warmth: 0.18)),
             (0.73, .init(x: -0.8, lean: -1.6, smile: 0.7)), (0.96, .rest)]
        }
    }
}

/// Small foreground marks anchor the scene without distracting from the face.
private struct HabitatForeground: View {
    let habitat: Habitat

    var body: some View {
        Canvas { context, size in
            let w = size.width, h = size.height
            for (x, y, factor) in [(0.10, 0.87, 1.0), (0.17, 0.93, 0.75), (0.86, 0.89, 0.9), (0.92, 0.81, 0.65)] {
                let p = CGPoint(x: w * x, y: h * y)
                switch habitat {
                case .meadow:
                    for blade in -1...1 {
                        var path = Path()
                        path.move(to: p)
                        path.addQuadCurve(to: .init(x: p.x + Double(blade) * 7 * factor, y: p.y - 13 * factor),
                                          control: .init(x: p.x + Double(blade) * 1.3, y: p.y - 9 * factor))
                        context.stroke(path, with: .color(Color(red: 0.18, green: 0.34, blue: 0.21).opacity(0.70)),
                                       style: StrokeStyle(lineWidth: 1.2 * factor, lineCap: .round))
                    }
                case .beach, .space:
                    let shape = Path(ellipseIn: CGRect(x: p.x - factor * 4, y: p.y - factor * 3,
                                                       width: factor * 9, height: factor * 4))
                    context.fill(shape, with: .color(habitat == .beach ? .white.opacity(0.38) : .black.opacity(0.22)))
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

    private var habitat: Habitat { Habitat(rawValue: pet.scene) ?? .meadow }
    private var trip: ExpeditionRun? { act == nil ? nil : pet.expeditions?.active }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .topLeading) {
            if let trip {
                TrailPlate(trail: trip.trail, stopIndex: trip.stopIndex)
                    .id("\(trip.trail.rawValue)-\(trip.stopIndex)").transition(.opacity)
            } else {
                HabitatIllustration(habitat: habitat)
                HabitatForeground(habitat: habitat)
            }
            VStack {
                Spacer(minLength: 46)
                if let act {
                    Button(action: act) {
                        RockView(pet: pet, animated: true, reaction: reaction)
                            .frame(maxWidth: .infinity).contentShape(Rectangle())
                    }
                    .buttonStyle(PebbleTouchStyle())
                    .disabled(pet.sleeping)
                    .accessibilityLabel("Pet \(pet.name)")
                    .accessibilityHint(pet.sleeping ? "Wake your pal before interacting" : "Give your pal a friendly pat")
                    .accessibilityIdentifier("petRock")
                } else {
                    RockView(pet: pet).frame(maxWidth: .infinity)
                }
                Spacer(minLength: 24)
            }
            Label(trip?.trail.title ?? habitat.caption, systemImage: trip?.trail.symbol ?? habitat.symbol)
                .font(.system(.caption, design: .serif, weight: .semibold))
                .foregroundStyle(Color(red: 0.19, green: 0.23, blue: 0.20))
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(Color(red: 1, green: 0.98, blue: 0.92), in: Capsule())
                .padding(13)
                .accessibilityLabel(trip.map { "Outing habitat: \($0.trail.title)" } ?? "Habitat: \(pet.scene)")
                .accessibilityIdentifier("homeHabitatContext")
        }
        .overlay(alignment: .bottomLeading) {
            if act != nil {
                Label(pet.sleeping ? "Sleeping" : "Tap to pet", systemImage: pet.sleeping ? "moon.stars.fill" : "hand.tap")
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
            if let find = pet.habitatFind {
                SpecimenBadge(find: find)
                    .frame(width: 45, height: 43)
                    .padding(12)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("On display: \(find.name)")
                .accessibilityIdentifier("homeKeepsake")
                .allowsHitTesting(false)
            }
        }
        .frame(minHeight: 245)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.42), value: trip?.stopIndex)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.42), value: trip?.trail)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(.white.opacity(0.33), lineWidth: 1)
            .allowsHitTesting(false))
    }
}

private struct PebbleTouchStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? 0.027 : 0)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: configuration.isPressed)
    }
}

struct RootView: View {
    @EnvironmentObject var store: PetStore
    var body: some View {
        TabView {
            HomeView().tabItem { Label("My Pal",systemImage:"heart.fill") }
            NavigationStack { ExpeditionView() }.tabItem { Label("Outings",systemImage:"leaf.fill") }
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
    @State private var showCare = false
    @State private var showOutingActions = false
    @State private var showExpeditions = false
    @State private var showHelp = false
    @Environment(\.dynamicTypeSize) private var typeSize
    var p: Pet { store.pet }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
#if DEBUG
                            fieldNotesLabel
#endif
                            Spacer(minLength: 8)
                            if !p.sleeping {
                            Button { showHelp = true } label: {
                                Image(systemName: "questionmark.circle")
                                    .accessibilityLabel("Getting started")
                                    .font(.subheadline.weight(.medium))
                                    .frame(minHeight: 44)
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(FieldGuide.moss)
                            .accessibilityIdentifier("homeHelp")
                            }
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
                    if p.sleeping {
                        Label(p.expeditions?.active == nil ? "Your pal is asleep." : "Outing paused while your pal sleeps.", systemImage: "moon.stars.fill")
                            .font(.subheadline).foregroundStyle(.secondary)
                            .accessibilityIdentifier("sleepingStatus")
                    } else {
                        if let trip = p.expeditions?.active, let stop = trip.nextStop { activeOutingCard(trip, stop) }
                        outingButton
                    }
                    if p.sleeping {
                        Button { store.act(.sleep) } label: {
                            Label("Wake up", systemImage: "sun.max.fill")
                                .font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                        }.buttonStyle(.borderedProminent).accessibilityIdentifier("careSleep")
                    } else {
                        Button { showCare = true } label: {
                            HStack {
                                Label("Care for your pal", systemImage: "heart.fill")
                                    .font(.system(.headline, design: .serif))
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption)
                            }
                            .padding(14).frame(maxWidth: .infinity, minHeight: 48)
                            .background(FieldGuide.panel(18))
                        }.buttonStyle(.plain).accessibilityIdentifier("careMenu")
                    }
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
                .toolbar(p.sleeping ? .hidden : .visible, for: .tabBar)
                .navigationDestination(isPresented: $showExpeditions) { ExpeditionView() }
                .toolbar {
                    if !p.sleeping {
                    ToolbarItem(placement:.topBarLeading) { Button("Rename") { draft = p.name; rename = true }.disabled(p.sleeping) }
                    ToolbarItem(placement:.topBarTrailing) {
                        Menu {
                            Button(store.sound ? "Turn sound effects off" : "Turn sound effects on") { store.toggleSounds() }
                            Button(store.music ? "Turn ambient music off" : "Turn ambient music on") { store.toggleMusic() }
                            Menu {
                                ForEach(PalDifficulty.allCases) { level in
                                    Button {
                                        if store.pet.setDifficulty(level) { store.save() }
                                    } label: {
                                        if p.effectiveDifficulty == level { Label(level.title, systemImage: "checkmark") }
                                        else { Text(level.title) }
                                    }
                                }
                            } label: { Label("Difficulty: \(p.effectiveDifficulty.title)", systemImage: "slider.horizontal.3") }
                            .disabled(p.sleeping || p.expeditions?.active != nil)

                            ShareLink(item:"Meet \(p.name), my level \(p.level) Pebble Pal!").disabled(p.sleeping)
                            Button("Reset pet",role:.destructive) { reset = true }.disabled(p.sleeping)
                        } label: { Image(systemName:"gearshape") }.accessibilityLabel("Settings")
                    }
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
                .sheet(isPresented: $showHelp) { gettingStarted }
                .sheet(isPresented: $showCare) { careSheet }


        }
    }
    private var careSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        FieldGuide.label("Spend time together")
                        Text(careSuggestion).font(.subheadline).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        LazyVGrid(columns: careColumns, spacing: 9) {
                            ForEach(Care.allCases, id: \.self) { action in
                                Button {
                                    if action == .feed { snacks = true } else { store.act(action); if store.pet.sleeping { showCare = false } }
                                } label: {
                                    careTile(action)
                                }
                                .buttonStyle(PebbleTouchStyle())
                                .disabled(p.sleeping && action != .sleep)
                                .opacity(p.sleeping && action != .sleep ? 0.48 : 1)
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

                }.padding(16).frame(maxWidth: 610).frame(maxWidth: .infinity)
            }.background(FieldGuide.paper.ignoresSafeArea())
                .navigationTitle("Care")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showCare = false } } }
        }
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

    private var gettingStarted: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 23) {
                    helpStep("1. Say hello", "hand.tap",
                             "Tap your pal, offer a snack, or try Polish. Care in any order, whenever you feel like it.")
                    helpStep("2. Bring something home", "leaf.fill",
                             "Start your first outing from Home. Spend supplies on a detour or keep them for later. Use Hint if you’re unsure. There’s no timer.")
                    helpStep("3. Make it yours", "shippingbox",
                             "Finish or head home to put your finds in the field cabinet. Display your favorite keepsake beside your pal, or let the latest find appear. Try a different path next time.")
                    helpStep("Stay a little longer", "heart.fill",
                             "Outings has trails and your field notebook. Style changes your pal and its home. Journal keeps your memories. It’s fine to take a break.")
                    helpStep("Choose your pace", "slider.horizontal.3", "Choose Relaxed, Balanced, Adventurous or Expert in Settings between outings. Higher difficulty means fewer supplies and faster care changes. No timers.")
                    helpStep("Listen in", "music.note",
                             "Tap Tune to play music for your pal. The separate ambient soundtrack is optional in Settings.")
                }
                .padding(22)
                .frame(maxWidth: 580, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle("Getting started")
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
        if p.sleeping { return "Wake your pal to continue caring or exploring." }
        if p.energy < 25 { return "A little low on energy. Try a nap." }
        if p.fullness < 35 { return "A snack would go down well." }
        if p.cleanliness < 38 { return "Try Polish to bring out the shine." }
        if p.interactions == 0 { return "Tap your pal to say hello, or choose a care action. There’s no wrong order." }
        return "Feed, polish, explore, or just hang out. There’s no daily checklist."
    }

    private func activeOutingCard(_ run: ExpeditionRun, _ stop: ExpeditionStop) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Exploring \(run.trail.title)", systemImage: run.trail.symbol)
                .font(.system(.headline, design: .serif))
                .accessibilityIdentifier("homeExpeditionContext")
            Text(stop.name).font(.title3.weight(.semibold))
                .accessibilityIdentifier("homeExpeditionStop")
            Text("Stop \(run.stopIndex + 1) of \(run.trail.stops.count) · \(run.supplies) supplies · \(run.carried.count) finds")
                .font(.subheadline).foregroundStyle(.secondary)
                .accessibilityIdentifier("homeExpeditionProgress")
            ProgressView(value: Double(run.stopIndex), total: Double(run.trail.stops.count))
                .accessibilityHidden(true)
            Button {
                showOutingActions.toggle()
            } label: {
                HStack {
                    Text(showOutingActions ? "Hide choices" : "Choose next step").font(.subheadline.weight(.semibold))
                    Spacer()
                    Image(systemName: showOutingActions ? "chevron.up" : "chevron.down")
                }.frame(minHeight: 44).contentShape(Rectangle())
            }.buttonStyle(.bordered).accessibilityIdentifier("homeExpeditionActions")
            if showOutingActions {
            Text(stop.prompt).font(.subheadline).fixedSize(horizontal: false, vertical: true)
            ForEach(stop.choices) { choice in
                Button { store.chooseOuting(choice, run: run) } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(choice.title).font(.subheadline.weight(.semibold))
                        Text(choice.supplyChange < 0 ? "Use \(-choice.supplyChange) supplies" : choice.supplyChange > 0 ? "Gain \(min(choice.supplyChange, ExpeditionRun.maxSupplies-run.supplies)) supplies" : "Keep your supplies")
                            .font(.caption).foregroundStyle(.secondary)
                    }.frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }.buttonStyle(.bordered)
                    .disabled(!run.canTake(choice))
                    .accessibilityIdentifier("homeExpeditionChoice-\(choice.id)")
            }
            Button { store.endOuting(run) } label: {
                Label("Return home", systemImage: "house").frame(minHeight: 44)
            }.buttonStyle(.bordered).accessibilityIdentifier("homeExpeditionReturn")
            }

        }
        .padding(15).frame(maxWidth: .infinity, alignment: .leading)
        .background(FieldGuide.panel(18))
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
            if first { store.beginOuting(.creek) }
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
struct CustomizeView: View {
    @EnvironmentObject var store: PetStore
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var quietMotion
    @State private var namingLook = false
    @State private var lookName = ""
    private let skins = [("Granite",1),("Marble",1),("Obsidian",3),("Jade",5),("Rose Quartz",7),("Gold",14),("Crystal",18),("Amethyst",6),("Jasper",8),("Sea Glass",11),("Basalt",16)]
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
                    DisclosureGroup("My saved looks") {
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(store.pet.outfits ?? []) { look in
                                HStack {
                                    Button {
                                        if store.pet.applyOutfit(look.id) { store.updateHabitatSound(); store.playCue(.dress); store.save() }
                                    } label: {
                                        VStack(alignment: .leading) {
                                            Text(look.name).font(.headline)
                                            Text("\(look.skin) · \(look.accessory) · \(look.scene)").font(.caption).foregroundStyle(.secondary)
                                        }
                                    }.buttonStyle(.plain).accessibilityIdentifier("savedLook-\(look.name)")
                                    Spacer()
                                    Button(role: .destructive) {
                                        if store.pet.deleteOutfit(look.id) { store.save() }
                                    } label: { Image(systemName: "trash") }.accessibilityLabel("Delete \(look.name)")
                                }.disabled(store.pet.sleeping)
                            }
                            Button("Save current look") { lookName = ""; namingLook = true }
                                .disabled(store.pet.sleeping || (store.pet.outfits?.count ?? 0) >= 12)
                                .accessibilityIdentifier("saveLook")
                        }.padding(.top, 8)
                    }.padding(15).background(FieldGuide.panel(18))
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
            .alert("Name your look", isPresented: $namingLook) {
                TextField("Look name", text: $lookName)
                Button("Save") { if store.pet.saveOutfit(named: lookName) { store.save() } }
                Button("Cancel", role: .cancel) {}
            }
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
                        if title == "Habitat" {
                            store.updateHabitatSound()
                            store.playCue(.scene)
                        } else {
                            store.playCue(.dress)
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
                    .disabled(locked || store.pet.sleeping)
                    .opacity(locked || store.pet.sleeping ? 0.65 : 1)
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
                "Rose Quartz": .pink, "Gold": .orange, "Crystal": .cyan, "Amethyst": .purple, "Jasper": .brown, "Sea Glass": .mint, "Basalt": .gray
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
                    let earned = store.pet.trophyIDs
                    let catalog = Pet.trophyCatalog.filter { $0.id != "legacy" || earned.contains("legacy") }
                    Text("\(catalog.filter { earned.contains($0.id) }.count) of \(catalog.count) earned")
                        .accessibilityIdentifier("trophyProgress")
                    ForEach(catalog.filter { earned.contains($0.id) }, id: \.id) { trophy in
                        VStack(alignment: .leading, spacing: 3) {
                            Label(trophy.title, systemImage: "trophy.fill").foregroundStyle(.primary)
                            Text(trophy.detail).font(.caption).foregroundStyle(.secondary)
                        }.accessibilityIdentifier("trophy-\(trophy.id)")
                    }
                    DisclosureGroup("More to discover") {
                        ForEach(catalog.filter { !earned.contains($0.id) }, id: \.id) { trophy in
                            VStack(alignment: .leading, spacing: 3) {
                                Label(trophy.title, systemImage: "trophy").foregroundStyle(.secondary)
                                Text(trophy.detail).font(.caption).foregroundStyle(.secondary)
                            }.accessibilityIdentifier("lockedTrophy-\(trophy.id)")
                        }
                    }.accessibilityIdentifier("lockedTrophies")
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
