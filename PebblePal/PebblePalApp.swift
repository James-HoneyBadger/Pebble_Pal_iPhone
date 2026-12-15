import SwiftUI
import Combine
import UIKit
import AudioToolbox

@MainActor final class PetStore: ObservableObject {
    @Published var pet: Pet
    @Published var message = "Hello, friend!"
    @Published var storageError = false
    @Published var recoveredSave = false
    private var unreadableSave = false
    @AppStorage("soundEnabled") var sound = true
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
        guard !unreadableSave else { return }
        do {
            try PetPersistence.save(pet, to: url)
            storageError = false
        } catch { storageError = true }
    }
    func act(_ care: Care, snack: Snack? = nil) {
        message = pet.care(care, snack: snack)
        if sound && care == .music { AudioServicesPlaySystemSound(1104) }
        save()
    }
    func tick() { pet.advance(); save() }
    func visit() { pet.visit(); save() }
    func reset() {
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
                .onReceive(timer) { _ in if phase == .active { store.tick() } }
                .onChange(of: phase) { _, value in
                    if value == .active { store.visit() } else { store.save() }
                }
        }
    }
}

struct RockShape: Shape {
    func path(in r: CGRect) -> Path {
        let w = r.width, h = r.height
        var p = Path()
        p.move(to: CGPoint(x: w*0.12,y:h*0.76))
        p.addQuadCurve(to: CGPoint(x:w*0.21,y:h*0.20), control: CGPoint(x:-w*0.06,y:h*0.48))
        p.addQuadCurve(to: CGPoint(x:w*0.76,y:h*0.12), control: CGPoint(x:w*0.45,y:-h*0.04))
        p.addQuadCurve(to: CGPoint(x:w*0.89,y:h*0.80), control: CGPoint(x:w*1.08,y:h*0.36))
        p.addQuadCurve(to: CGPoint(x:w*0.12,y:h*0.76), control: CGPoint(x:w*0.48,y:h*1.03))
        p.closeSubpath(); return p
    }
}
struct RockView: View {
    let pet: Pet
    var tint: Color {
        switch pet.skin {
        case "Marble": .init(red:0.83,green:0.81,blue:0.77)
        case "Obsidian": .init(red:0.27,green:0.29,blue:0.34)
        case "Jade": .green
        case "Rose Quartz": .pink
        case "Gold": .yellow
        case "Crystal": .cyan
        default: .gray
        }
    }
    var body: some View {
        ZStack {
            Ellipse().fill(.black.opacity(0.14)).frame(width: 165,height: 23).offset(y: 69)
            RockShape().fill(LinearGradient(colors:[tint.opacity(0.65),tint,tint.opacity(0.95)],startPoint:.topLeading,endPoint:.bottomTrailing))
                .overlay(RockShape().strokeBorderEquivalent)
                .frame(width: 198,height: 150)
            HStack(spacing: 32) {
                ForEach(0..<2) { _ in
                    if pet.sleeping { Capsule().fill(.black.opacity(0.8)).frame(width: 23,height: 4) }
                    else { ZStack { Circle().fill(.white).frame(width:30,height:30); Circle().fill(.black).frame(width:15,height:15).offset(x:2,y:1) } }
                }
            }.offset(y:-8)
            Path { p in
                p.move(to: CGPoint(x: 2, y: pet.happiness < 30 ? 18 : 4))
                p.addQuadCurve(to: CGPoint(x: 30, y: pet.happiness < 30 ? 18 : 4), control: CGPoint(x: 16, y: pet.happiness < 30 ? -4 : 26))
            }.stroke(.black.opacity(0.8), style: StrokeStyle(lineWidth: 3, lineCap: .round)).frame(width: 32, height: 22).offset(y:25)
            if pet.accessory != "None" { Text(["Top Hat":"🎩","Bow":"🎀","Crown":"👑","Shades":"🕶️"][pet.accessory] ?? "🌸").font(.system(size:45)).offset(y: pet.accessory == "Shades" ? -7 : -69) }
        }.frame(height: 180).accessibilityHidden(true)
    }
}
extension RockShape { var strokeBorderEquivalent: some View { stroke(.black.opacity(0.12), lineWidth: 2) } }

struct RootView: View {
    @EnvironmentObject var store: PetStore
    var body: some View {
        TabView {
            HomeView().tabItem { Label("My Pal",systemImage:"heart.fill") }
            GamesView().tabItem { Label("Play",systemImage:"gamecontroller.fill") }
            CustomizeView().tabItem { Label("Style",systemImage:"paintpalette.fill") }
            JournalView().tabItem { Label("Journal",systemImage:"book.fill") }
        }.tint(.teal)
    }
}
struct HomeView: View {
    @EnvironmentObject var store: PetStore
    @State private var snacks = false
    @State private var rename = false
    @State private var draft = ""
    @State private var reset = false
    var p: Pet { store.pet }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(spacing: 8) {
                        Text(p.name).font(.largeTitle.bold())
                        Text("Level \(p.level)  •  \(p.age) days old  •  \(p.streak) day streak").font(.subheadline).foregroundStyle(.secondary)
                        Button { store.act(.pet) } label: { RockView(pet:p) }.buttonStyle(.plain).accessibilityLabel("Pet \(p.name)")
                        Text(store.message).font(.body).multilineTextAlignment(.center).accessibilityIdentifier("petMessage")
                        ProgressView(value:Double(p.xp),total:Double(p.neededXP)) { Text("\(p.xp) / \(p.neededXP) XP").font(.caption) }
                    }.padding().frame(maxWidth:.infinity).background(sceneColor.gradient,in:RoundedRectangle(cornerRadius:24))
                    VStack(spacing:10) {
                        stat("Happiness", "face.smiling", p.happiness, .orange)
                        stat("Fullness", "fork.knife", p.fullness, .green)
                        stat("Energy", "bolt.fill", p.energy, .blue)
                        stat("Cleanliness", "sparkles", p.cleanliness, .purple)
                        stat("Bond", "heart.fill", p.bond, .pink)
                    }.padding().background(.thinMaterial,in:RoundedRectangle(cornerRadius:20))
                    LazyVGrid(columns:[GridItem(.adaptive(minimum:95),spacing:10)],spacing:10) {
                        ForEach(Care.allCases,id:\.self) { action in
                            Button {
                                if action == .feed { snacks = true } else { store.act(action) }
                            } label: {
                                VStack(spacing:7) {
                                    Image(systemName:action.icon).font(.title2)
                                    Text(action == .sleep && p.sleeping ? "Wake" : action.rawValue).font(.subheadline.weight(.semibold))
                                }.frame(maxWidth:.infinity,minHeight:74).background(.thinMaterial,in:RoundedRectangle(cornerRadius:16))
                            }.buttonStyle(.plain).disabled(p.sleeping && action != .sleep && action != .pet)
                        }
                    }
                    if store.storageError {
                        VStack { Text("Save unavailable. Existing files are preserved.").foregroundStyle(.red); Button("Retry save") { store.save() } }
                    }
                    if store.recoveredSave { Text("Recovered your pal from the previous saved copy.").font(.footnote).foregroundStyle(.secondary) }
                }.padding()
            }.navigationTitle("Pebble Pal").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement:.topBarLeading) { Button("Rename") { draft = p.name; rename = true } }
                    ToolbarItem(placement:.topBarTrailing) {
                        Menu {
                            Button(store.sound ? "Mute sounds" : "Enable sounds") { store.sound.toggle() }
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
    var sceneColor: Color {
        switch p.scene { case "Beach": .yellow.opacity(0.2); case "Space": .indigo.opacity(0.25); default: .teal.opacity(0.16) }
    }
    func stat(_ title: String,_ icon: String,_ v:Double,_ color:Color) -> some View {
        HStack { Label(title,systemImage:icon).font(.subheadline).frame(minWidth:100,alignment:.leading); ProgressView(value:v,total:100).tint(color); Text("\(Int(v))").monospacedDigit().font(.caption) }.accessibilityElement(children:.combine)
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
    let moves = ["Rock","Paper","Scissors"]
    var body: some View {
        NavigationStack {
            List {
                Section("Rock, paper, scissors") {
                    Text(result).accessibilityIdentifier("gameResult")
                    HStack {
                        ForEach(0..<3) { i in Button(moves[i]) { rps(i) }.buttonStyle(.bordered) }
                    }.disabled(store.pet.sleeping || store.pet.energy < 10)
                    Text("Wins: \(store.pet.wins) • Games: \(store.pet.games)").foregroundStyle(.secondary)
                }
                Section("Gem match") {
                    LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:3),spacing:8) {
                        ForEach(cards.indices,id:\.self) { i in
                            Button { flip(i) } label: {
                                Text(matched.contains(i) || revealed.contains(i) ? ["💎","🔮","⭐","🌙","🟢","🟣"][cards[i]] : "?").font(.title).frame(maxWidth:.infinity,minHeight:56).background(.teal.opacity(0.12),in:RoundedRectangle(cornerRadius:12))
                            }.buttonStyle(.plain).disabled(locked || matched.contains(i) || revealed.contains(i) || store.pet.sleeping || store.pet.energy < 10).accessibilityLabel(matched.contains(i) || revealed.contains(i) ? "Gem \(cards[i]+1)" : "Hidden card \(i+1)")
                        }
                    }
                    if matched.count == cards.count { Text("All pairs found!").foregroundStyle(.teal) }
                    Button("New game") { round = UUID(); cards.shuffle(); revealed=[]; matched=[]; locked=false }
                }
                if store.pet.sleeping || store.pet.energy < 10 { Text("Your pal needs a rest before playing.") }
            }.navigationTitle("Play")
        }
    }
    func rps(_ i:Int) {
        let j = Int.random(in:0..<3), win = (i+2)%3 == j
        if store.pet.play(win:win) { result = "You: \(moves[i]) · Pal: \(moves[j]). " + (i == j ? "Draw!" : win ? "You win!" : "Pal wins!"); store.save() }
    }
    func flip(_ i:Int) {
        revealed.append(i)
        guard revealed.count == 2 else { return }
        let a = revealed[0], b = revealed[1]
        if cards[a] == cards[b] {
            matched.formUnion([a,b]); revealed = []
            if matched.count == cards.count { _ = store.pet.play(win:true); store.save() }
        } else {
            locked=true; let token = round
            DispatchQueue.main.asyncAfter(deadline:.now()+0.7) { guard token == round else { return }; revealed=[]; locked=false }
        }
    }
}
struct CustomizeView: View {
    @EnvironmentObject var store: PetStore
    let skins = [("Granite",1),("Marble",1),("Obsidian",3),("Jade",5),("Rose Quartz",7),("Gold",14),("Crystal",18)]
    let hats = [("None",1),("Top Hat",1),("Bow",1),("Shades",2),("Crown",3),("Flower",4)]
    let scenes = [("Meadow",1),("Beach",5),("Space",8)]
    var body: some View {
        NavigationStack {
            List {
                RockView(pet:store.pet).frame(maxWidth:.infinity)
                options("Stone",skins,store.pet.skin) { store.pet.skin = $0 }
                options("Accessories",hats,store.pet.accessory) { store.pet.accessory = $0 }
                options("Scene",scenes,store.pet.scene) { store.pet.scene = $0 }
            }.navigationTitle("Style")
        }
    }
    func options(_ title:String,_ items:[(String,Int)],_ current:String,_ choose:@escaping(String)->Void) -> some View {
        Section(title) {
            ForEach(items,id:\.0) { item in
                Button { choose(item.0); store.save() } label: {
                    HStack { Text(item.0); Spacer(); if item.0 == current { Image(systemName:"checkmark") } else if store.pet.level < item.1 { Label("Level \(item.1)",systemImage:"lock").foregroundStyle(.secondary) } }
                }.disabled(store.pet.level < item.1)
            }
        }
    }
}
struct JournalView: View {
    @EnvironmentObject var store: PetStore
    var body: some View {
        NavigationStack {
            List {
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
