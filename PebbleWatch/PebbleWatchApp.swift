import SwiftUI
import WatchKit
import Combine

@main struct PebbleWatchApp: App {
    @StateObject private var store = CompanionStore()
    @Environment(\.scenePhase) private var phase
    private let timer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()
    var body: some Scene {
        WindowGroup {
            WatchHome().environmentObject(store)
                .onReceive(timer) { _ in if phase == .active { store.tick() } }
                .onChange(of: phase) { _, next in
                    if next == .active { store.visit() } else { store.save() }
                }
        }
    }
}

struct WatchHome: View {
    @EnvironmentObject private var store: CompanionStore
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 4) {
                    Button { respond(.pet) } label: {
                        MiniRock(pet: store.pet)
                            .scaleEffect(0.74).frame(width: 100, height: 48)
                    }.buttonStyle(.plain).accessibilityLabel("Pet \(store.pet.name)")
                    HStack(spacing:4) { Text(store.pet.name).font(.headline).lineLimit(1); Text("Lv \(store.pet.level)").font(.caption2).foregroundStyle(.secondary) }
                    Text(store.mood).font(.caption2).foregroundStyle(.secondary)
                    HStack(spacing: 4) {
                        Meter(icon: "heart.fill", title: "Happiness", value: store.pet.happiness, tint: .pink)
                        Meter(icon: "fork.knife", title: "Fullness", value: store.pet.fullness, tint: .green)
                        Meter(icon: "bolt.fill", title: "Energy", value: store.pet.energy, tint: .yellow)
                    }
                    HStack {
                        NavigationLink { SnackList() } label: { Label("Feed", systemImage: "fork.knife").font(.caption) }
                            .disabled(store.pet.sleeping)
                        NavigationLink { PolishView() } label: { Label("Polish", systemImage: "sparkles").font(.caption) }
                            .disabled(store.pet.sleeping)
                    }
                    Text(store.message).font(.caption2).multilineTextAlignment(.center).accessibilityIdentifier("watchMessage")
                    Button { respond(.sleep) } label: {
                        Label(store.pet.sleeping ? "Wake" : "Nap", systemImage: store.pet.sleeping ? "sun.max.fill" : "moon.stars.fill")
                    }
                    NavigationLink { WatchGames() } label: { Label("Play", systemImage: "gamecontroller.fill") }
                    NavigationLink { WatchDetails() } label: { Label("My pal", systemImage: "heart.text.clipboard") }
                    if store.saveFailed { Text("Save unavailable. Your previous file is preserved.").font(.caption2).foregroundStyle(.orange) }
                    if store.recovered { Text("Recovered from backup.").font(.caption2).foregroundStyle(.secondary) }
                }.padding(.horizontal, 3)
            }.navigationTitle("Pebble Pal").navigationBarTitleDisplayMode(.inline)
        }.tint(.teal)
    }
    private func respond(_ action: Care) {
        if store.care(action) { WKInterfaceDevice.current().play(.success) }
    }
}
struct MiniRock: View {
    let pet: Pet
    var body: some View {
        ZStack {
            Ellipse().fill(.black.opacity(0.4)).frame(width: 82,height: 10).offset(y:31)
            RoundedRectangle(cornerRadius: 28).fill(CompanionStyle.tint(pet.skin).gradient)
                .frame(width: 90,height: 60).rotationEffect(.degrees(-7))
                .overlay { RoundedRectangle(cornerRadius: 28).stroke(.white.opacity(0.28),lineWidth: 1).rotationEffect(.degrees(-7)) }
            HStack(spacing: 15) {
                ForEach(0..<2) { _ in
                    if pet.sleeping { Capsule().fill(.black).frame(width: 12,height: 3) }
                    else { ZStack { Circle().fill(.white).frame(width: 15); Circle().fill(.black).frame(width: 8).offset(x: 1) } }
                }
            }.offset(y:-5)
            Path { path in
                path.move(to: CGPoint(x: 1,y: pet.happiness < 30 ? 8 : 2))
                path.addQuadCurve(to: CGPoint(x: 16,y: pet.happiness < 30 ? 8 : 2), control: CGPoint(x: 8.5,y: pet.happiness < 30 ? 0 : 11))
            }.stroke(.black,style:StrokeStyle(lineWidth:2,lineCap:.round)).frame(width:17,height:10).offset(y:14)
        }.accessibilityHidden(true)
    }
}
struct Meter: View {
    let icon, title: String
    let value: Double
    let tint: Color
    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: icon).font(.caption2).foregroundStyle(tint)
            ProgressView(value: value,total:100).tint(tint)
        }.accessibilityElement(children: .ignore).accessibilityLabel(title).accessibilityValue("\(Int(value)) percent")
    }
}
struct SnackList: View {
    @EnvironmentObject private var store: CompanionStore
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        List(Snack.all) { snack in
            Button {
                if store.care(.feed,snack:snack) { WKInterfaceDevice.current().play(.success); dismiss() }
            } label: {
                VStack(alignment:.leading) {
                    Text(snack.id)
                    Text(store.pet.level >= snack.level ? "+\(snack.fullness) fullness" : "Level \(snack.level)").font(.caption2).foregroundStyle(.secondary)
                }
            }.disabled(store.pet.level < snack.level)
        }.navigationTitle("Snack")
    }
}
struct PolishView: View {
    @EnvironmentObject private var store: CompanionStore
    @State private var crown = 0.0
    @State private var finished = false
    var body: some View {
        VStack(spacing: 6) {
            MiniRock(pet: store.pet).scaleEffect(1 + crown * 0.1).frame(height: 65)
            ProgressView(value: crown,total: 1).tint(.mint)
            Text(finished ? "Sparkling!" : "Turn the Crown").font(.caption)
            Button(finished ? "Polish again" : "Polish now") {
                if finished { finished = false; crown = 0 }
                else { complete() }
            }.accessibilityHint("Alternative to turning the Digital Crown")
        }.focusable().digitalCrownRotation($crown, from:0, through:1, by:0.05, sensitivity:.medium, isContinuous:false, isHapticFeedbackEnabled:true)
            .onChange(of: crown) { _, new in if new >= 0.999 { complete() } }
            .navigationTitle("Polish")
    }
    private func complete() {
        guard !finished else { return }
        finished = true; crown = 1
        if store.care(.polish) { WKInterfaceDevice.current().play(.success) }
    }
}
struct WatchGames: View {
    @EnvironmentObject private var store: CompanionStore
    var body: some View {
        VStack(spacing: 5) {
            Text("Rock paper scissors").font(.caption.bold())
            ForEach(RockMove.allCases) { move in
                Button { store.play(move); WKInterfaceDevice.current().play(.click) } label: { Label(move.rawValue,systemImage:move.symbol) }
                    .disabled(store.pet.sleeping || store.pet.energy < 10)
            }
            Text(store.message).font(.caption2)
        }.navigationTitle("Play")
    }
}
struct WatchDetails: View {
    @EnvironmentObject private var store: CompanionStore
    @State private var name = ""
    var body: some View {
        List {
            Section("Your companion") {
                Text("Level \(store.pet.level) · \(store.pet.xp)/\(store.pet.neededXP) XP")
                Text("\(store.pet.age) days together")
                Text("Bond: \(Int(store.pet.bond))%")
                TextField("Rename",text:$name).onSubmit { store.rename(name); name = "" }
            }
            Section("Skins") {
                ForEach(CompanionStyle.skins,id:\.name) { option in
                    Button { store.chooseSkin(option.name) } label: {
                        HStack { Text(option.name); Spacer(); if store.pet.skin == option.name { Image(systemName: "checkmark") } }
                    }.disabled(store.pet.level < option.level)
                }
            }
            Section("Trophies") {
                if store.pet.trophies.isEmpty { Text("Care for your pebble to earn trophies.") }
                ForEach(store.pet.trophies,id:\.self) { Text($0) }
            }
        }.navigationTitle("My pal")
    }
}
