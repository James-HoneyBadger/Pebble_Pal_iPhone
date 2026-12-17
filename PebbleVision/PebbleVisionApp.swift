import SwiftUI
import RealityKit
import Combine
import UIKit

@MainActor final class HabitatPresence: ObservableObject {
    @Published var count = 0
}

@main struct PebbleVisionApp: App {
    @StateObject private var store = CompanionStore()
    @StateObject private var habitatPresence = HabitatPresence()
    @Environment(\.scenePhase) private var phase
    private let timer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()
    var body: some SwiftUI.Scene {
        WindowGroup("Pebble Pal") {
            SpatialHome().environmentObject(store).environmentObject(habitatPresence)
                .onReceive(timer) { _ in if phase == .active { store.tick() } }
                .onChange(of: phase) { _, next in
                    if next == .active { store.visit() } else { store.save() }
                }
        }.defaultSize(width: 1040,height: 660)
        WindowGroup("Pebble Habitat",id:"habitat") {
            HabitatVolume().environmentObject(store).environmentObject(habitatPresence)
        }.windowStyle(.volumetric).defaultSize(width:0.55,height:0.36,depth:0.50,in:.meters)
    }
}

struct SpatialHome: View {
    @EnvironmentObject private var store: CompanionStore
    @Environment(\.openWindow) private var openWindow
    @EnvironmentObject private var habitatPresence: HabitatPresence
    @State private var rotation = 0.0
    @State private var name = ""
    @State private var showJournal = false
    @State private var showPlay = false
    var body: some View {
        HStack(spacing: 26) {
            VStack(alignment: .leading,spacing: 12) {
                HStack { VStack(alignment:.leading) {
                    Text(store.pet.name).font(.largeTitle.bold())
                    Text("\(store.mood) · Level \(store.pet.level)").font(.title3).foregroundStyle(.secondary)
                }; Spacer(); Button { openWindow(id:"habitat") } label: { Label(habitatPresence.count > 0 ? "Habitat open" : "Open habitat",systemImage:"visionpro") }.accessibilityIdentifier("openHabitat").disabled(habitatPresence.count > 0) }
                SpatialRock(rotation: rotation, compact: true).frame(maxWidth:.infinity,maxHeight:.infinity)
                    .background(.black.opacity(0.14),in:RoundedRectangle(cornerRadius:26))
                    .accessibilityLabel("Three-dimensional pebble habitat")
                HStack {
                    Image(systemName:"arrow.trianglehead.clockwise.rotate.90")
                    Slider(value:$rotation,in:-180...180).accessibilityLabel("Rotate pebble")
                    Button("Front") { rotation = 0 }
                }
                Text(store.message).font(.title3).multilineTextAlignment(.center).frame(maxWidth:.infinity).accessibilityIdentifier("visionMessage")
                Text("Gaze at your pebble and pinch to pet it.").font(.caption).foregroundStyle(.secondary).frame(maxWidth:.infinity)
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
            ScrollView {
                VStack(alignment:.leading,spacing: 16) {
                    Text("Care").font(.title2.bold())
                    stat("Happiness",store.pet.happiness,.pink)
                    stat("Fullness",store.pet.fullness,.green)
                    stat("Energy",store.pet.energy,.yellow)
                    stat("Cleanliness",store.pet.cleanliness,.cyan)
                    stat("Bond",store.pet.bond,.mint)
                    ProgressView(value:Double(store.pet.xp),total:Double(store.pet.neededXP)) { Text("Level \(store.pet.level) experience") }
                    Grid(alignment:.leading,horizontalSpacing:10,verticalSpacing:10) {
                        GridRow {
                            Menu { ForEach(Snack.all) { snack in Button(snack.id) { store.care(.feed,snack:snack) }.disabled(store.pet.level < snack.level) } } label: { Label("Feed",systemImage:"fork.knife") }.disabled(store.pet.sleeping)
                            Button { store.care(.polish) } label: { Label("Polish",systemImage:"sparkles") }.disabled(store.pet.sleeping)
                        }
                        GridRow {
                            Button { store.care(.pet) } label: { Label("Pet",systemImage:"hand.raised.fill") }.accessibilityIdentifier("visionPet")
                            Button { store.care(.sleep) } label: { Label(store.pet.sleeping ? "Wake" : "Nap",systemImage:"moon.stars.fill") }
                        }
                    }.buttonStyle(.bordered)
                    Divider()
                    Text("Habitat").font(.title2.bold())
                    Picker("Scene",selection:Binding(get:{store.pet.scene},set:{store.chooseScene($0)})) {
                        ForEach(CompanionStyle.scenes,id:\.self) { Text($0).tag($0) }
                    }.pickerStyle(.segmented)
                    Picker("Stone",selection:Binding(get:{store.pet.skin},set:{store.chooseSkin($0)})) {
                        ForEach(CompanionStyle.skins,id:\.name) { option in
                            Text(option.name + (store.pet.level < option.level ? " · Lv \(option.level)" : "")).tag(option.name).disabled(store.pet.level < option.level)
                        }
                    }
                    HStack {
                        TextField("Name",text:$name)
                        Button("Rename") { store.rename(name); name="" }.disabled(name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
                    }
                    HStack {
                        Button { showPlay = true } label: { Label("Play",systemImage:"gamecontroller.fill") }
                        Button { showJournal = true } label: { Label("Journal",systemImage:"book.fill") }
                    }
                    if store.saveFailed { Text("Save unavailable. Existing files are preserved.").foregroundStyle(.orange) }
                    if store.recovered { Text("Recovered from backup.").foregroundStyle(.secondary) }
                }.padding(5)
            }.frame(width:335)
        }.padding(28)
        .sheet(isPresented:$showPlay) {
            VStack(spacing:20) {
                Text("Rock paper scissors").font(.largeTitle)
                HStack { ForEach(RockMove.allCases) { move in
                    Button { store.play(move) } label: { Label(move.rawValue,systemImage:move.symbol) }.disabled(store.pet.sleeping || store.pet.energy < 10)
                } }
                Text(store.message)
                Button("Done") { showPlay=false }
            }.padding(36)
        }
        .sheet(isPresented:$showJournal) {
            VStack(alignment:.leading) {
                HStack { Text("Journal").font(.largeTitle); Spacer(); Button("Done") { showJournal=false } }
                List(store.pet.journal) { entry in VStack(alignment:.leading) { Text(entry.text); Text(entry.date,style:.date).font(.caption).foregroundStyle(.secondary) } }
                if store.pet.journal.isEmpty { Text("Your adventures will appear here.") }
            }.padding(30).frame(minWidth:480,minHeight:420)
        }
    }
    func stat(_ label:String,_ value:Double,_ tint:Color)-> some View {
        VStack(alignment:.leading,spacing:3) {
            HStack { Text(label); Spacer(); Text("\(Int(value))%").monospacedDigit() }.font(.caption)
            ProgressView(value:value,total:100).tint(tint)
        }.accessibilityElement(children:.combine)
    }
}

struct HabitatVolume: View {
    @EnvironmentObject private var store: CompanionStore
    @EnvironmentObject private var habitatPresence: HabitatPresence
    @Environment(\.scenePhase) private var phase
    var body: some View {
        SpatialRock(rotation: 0, compact: false)
            .accessibilityElement(children:.ignore).accessibilityLabel("Pebble habitat volume")
            .onAppear { habitatPresence.count += 1; store.visit() }
            .onDisappear { habitatPresence.count = max(0,habitatPresence.count - 1); store.save() }
            .onChange(of: phase) { _, next in if next == .active { store.visit() } else { store.save() } }
    }
}

struct SpatialRock: View {
    @EnvironmentObject private var store: CompanionStore
    let rotation: Double
    let compact: Bool
    var body: some View {
        // A true 3D scene composed of RealityKit entities, not a flat illustration.
        RealityView { content in
            let root = Entity(); root.name = "habitat"
            let ground = makeSphere(name:"ground",radius:0.19,color:UIColor(red:0.23,green:0.36,blue:0.26,alpha:1))
            ground.scale = [1,0.13,1]; ground.position.y = -0.098
            root.addChild(ground)
            for (index,pos) in [SIMD3<Float>(-0.12,-0.06,0.09), [0.13,-0.07,0.08],[0.10,-0.07,-0.12],[-0.13,-0.07,-0.09],[-0.08,-0.075,0.15]].enumerated() {
                let stone = makeSphere(name:"decoration\(index)",radius:0.025,color:.gray)
                stone.position=pos; stone.scale=[1.2,0.55,0.85]; root.addChild(stone)
            }
            let garden = Entity(); garden.name = "Meadow"
            for (i,position) in [SIMD3<Float>(-0.13,-0.055,-0.06),[0.14,-0.055,-0.07],[-0.10,-0.055,0.11]].enumerated() {
                for blade in -1...1 {
                    let leaf = makeSphere(name:"leaf",radius:0.020,color:UIColor(red:0.36,green:0.65,blue:0.31,alpha:1))
                    leaf.scale = [0.18,1.35,0.18]
                    leaf.position = position + [Float(blade)*0.013,0.015,0]
                    leaf.orientation = simd_quatf(angle:Float(blade)*0.36,axis:[0,0,1])
                    garden.addChild(leaf)
                }
                if i == 0 { let flower=makeSphere(name:"flower",radius:0.011,color:.yellow); flower.position=position + [0,0.04,0]; garden.addChild(flower) }
            }
            root.addChild(garden)
            let beach=Entity(); beach.name="Beach"
            for i in 0..<5 {
                let shell=makeSphere(name:"shell",radius:0.012,color:UIColor(red:0.96,green:0.79,blue:0.56,alpha:1))
                shell.scale=[0.75,0.5,1.2]; shell.position=[-0.13+Float(i)*0.013,-0.063,0.08+Float(i%2)*0.013]; beach.addChild(shell)
            }
            let water=makeSphere(name:"tidepool",radius:0.052,color:.systemTeal)
            water.scale=[1,0.08,0.7]; water.position=[0.10,-0.073,-0.08]; beach.addChild(water); root.addChild(beach)
            let space=Entity(); space.name="Space"
            for (i,position) in [SIMD3<Float>(-0.13,0.07,-0.05),[0.14,0.10,-0.09],[0.13,-0.025,0.05],[-0.09,0.10,-0.13]].enumerated() {
                let planet=makeSphere(name:"planet",radius:i==1 ? 0.023:0.008,color:i==1 ? .systemPurple:.systemYellow)
                planet.position=position; space.addChild(planet)
            }
            root.addChild(space)
            let rock = Entity(); rock.name = "pebble"; rock.position.y = -0.018
            let body = makeSphere(name:"body",radius:0.10,color:.lightGray)
            body.scale = [1.15,0.76,0.83]
            body.components.set(InputTargetComponent()); body.components.set(CollisionComponent(shapes:[.generateSphere(radius:0.10)]))
            body.components.set(HoverEffectComponent())
            rock.addChild(body)
            for n in 0..<2 {
                let x:Float = n == 0 ? -0.037 : 0.037
                let eye = makeSphere(name:"eye\(n)",radius:0.019,color:.white)
                eye.position = [x,0.021,0.074]; eye.scale = [1,1,0.35]; rock.addChild(eye)
                let pupil = makeSphere(name:"pupil\(n)",radius:0.009,color:.black)
                pupil.position=[x+0.002,0.021,0.081]; pupil.scale=[1,1,0.35]; rock.addChild(pupil)
                let lid = makeSphere(name:"lid\(n)",radius:0.015,color:.darkGray)
                lid.position=[x,0.021,0.080]; lid.scale=[1,0.17,0.35]; rock.addChild(lid)
            }
            for i in 0..<9 {
                let bead=makeSphere(name:"smile\(i)",radius:0.0038,color:.darkGray)
                bead.position=[Float(i-4)*0.006,-0.032+Float((i-4)*(i-4))*0.0009,0.077]
                rock.addChild(bead)
            }
            let highlight = makeSphere(name:"shine",radius:0.014,color:.white)
            highlight.scale=[0.45,1.2,0.25]; highlight.position=[-0.048,0.049,0.061]; rock.addChild(highlight)
            root.addChild(rock)
            if compact { root.scale = [0.72,0.72,0.72]; root.position.y = 0.025 }
            content.add(root)
            update(root)
        } update: { content in
            if let root=content.entities.first { update(root) }
        }
        .gesture(TapGesture().targetedToAnyEntity().onEnded { _ in store.care(.pet) })
    }
    private func makeSphere(name:String,radius:Float,color:UIColor)->ModelEntity {
        let e=ModelEntity(mesh:.generateSphere(radius:radius),materials:[SimpleMaterial(color:color,roughness:0.65,isMetallic:false)])
        e.name=name; return e
    }
    private func update(_ root: Entity) {
        guard let rock = root.findEntity(named:"pebble") else { return }
        rock.orientation=simd_quatf(angle:Float(rotation)*Float.pi/180,axis:[0,1,0])
        rock.scale = store.pet.sleeping ? [1,0.93,1] : [1,1,1]
        let tint=UIColor(CompanionStyle.tint(store.pet.skin))
        if let body=rock.findEntity(named:"body") as? ModelEntity {
            body.model?.materials=[SimpleMaterial(color:tint,roughness:.float(Float(1-store.pet.cleanliness/145)),isMetallic:store.pet.skin=="Gold")]
        }
        for n in 0..<2 {
            rock.findEntity(named:"eye\(n)")?.isEnabled = !store.pet.sleeping
            rock.findEntity(named:"pupil\(n)")?.isEnabled = !store.pet.sleeping
            rock.findEntity(named:"lid\(n)")?.isEnabled = store.pet.sleeping
        }
        for i in 0..<9 { rock.findEntity(named:"smile\(i)")?.position.y = -0.028 + Float((i-4)*(i-4))*Float(store.pet.happiness < 30 ? -0.0009 : 0.0009) }
        rock.findEntity(named:"shine")?.isEnabled = store.pet.cleanliness >= 55
        for scene in CompanionStyle.scenes { root.findEntity(named:scene)?.isEnabled = scene == store.pet.scene }
        if let ground=root.findEntity(named:"ground") as? ModelEntity {
            let color:UIColor = switch store.pet.scene {
                case "Beach": UIColor(red:0.73,green:0.60,blue:0.38,alpha:1)
                case "Space": UIColor(red:0.22,green:0.20,blue:0.35,alpha:1)
                default: UIColor(red:0.23,green:0.43,blue:0.27,alpha:1)
            }
            ground.model?.materials=[SimpleMaterial(color:color,isMetallic:false)]
        }
    }
}
