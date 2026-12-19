import SwiftUI

struct ExpeditionView: View {
    var onTrailStarted: () -> Void = {}
    @EnvironmentObject private var store: PetStore
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var showingCabinet = false
    @State private var showingNearby = false
    @State private var shownHint: String?
    private var progress: ExpeditionProgress { store.pet.expeditions ?? ExpeditionProgress() }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if !store.pet.sleeping {
                    Button { showingNearby = true } label: { Label("Nearby pals", systemImage: "person.2") }.buttonStyle(.bordered).accessibilityIdentifier("nearbyPals")
                }
                if store.pet.sleeping {
                    Label("Your pal is asleep. Wake your pal on My Pal to continue.", systemImage: "moon.stars.fill")
                        .font(.headline).accessibilityIdentifier("outingSleepPaused")
                } else if let run = progress.active, let stop = run.nextStop {
                    activeTrail(run, stop)
                } else {
                    if let report = progress.report { recap(report) }
                    trailPicker
                    notebook
                }
                cabinetButton
            }
            .frame(maxWidth: 620)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Expeditions")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !store.pet.sleeping, let run = progress.active, run.nextStop != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        let key = hintKey(run)
                        shownHint = shownHint == key ? nil : key
                    } label: {
                        Label(shownHint == hintKey(run) ? "Hide hint" : "Hint", systemImage: "lightbulb")
                    }
                    .accessibilityIdentifier("expeditionHintButton")
                }
            }
        }
        .sheet(isPresented: $showingCabinet) { cabinet }
        .sheet(isPresented: $showingNearby) { NearbyView(pal: NearbyPal(store.pet)) }
    }

    private var trailPicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Pick a trail").font(.title2.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                Text("Find something to bring home. \(store.pet.effectiveDifficulty.title) difficulty · \(store.pet.effectiveDifficulty.supplies) supplies. No timer.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(ExpeditionTrail.allCases) { trail in
                Button {
                    store.beginOuting(trail)
                    if store.pet.expeditions?.active?.trail == trail { onTrailStarted() }
                } label: {
                    HStack(spacing: 14) {
                        TrailPlate(trail: trail)
                            .frame(width: 66, height: 53)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(trail.title).font(.headline)
                            Text(trail == .creek && progress.finishedTrails.isEmpty
                                 ? "A good first walk" : trail.detail)
                                .font(.subheadline).foregroundStyle(.secondary)
                            let found = progress.finds.filter { $0.trail == trail }.count
                            Text("\(found)/4 finds · \(progress.stamps(for: trail).count)/3 stamps")
                                .font(.caption).foregroundStyle(.secondary)
                            if progress.finishedTrails.contains(trail) {
                                Label("Trail explored", systemImage: "checkmark.circle")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Spacer(minLength: 4)
                        Image(systemName: "chevron.right").font(.caption.weight(.bold))
                            .foregroundStyle(.secondary).accessibilityHidden(true)
                    }
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                    .padding(13)
                    .background(.background, in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("expeditionTrail-\(trail.rawValue)")
                .accessibilityHint("Start this trail")
            }
        }
    }

    private var notebook: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 14) {
                Text("Try different paths with your pal. Stamps stay earned forever; there is no deadline.")
                    .font(.subheadline).foregroundStyle(.secondary)
                ForEach(ExpeditionTrail.allCases) { trail in
                    VStack(alignment: .leading, spacing: 9) {
                        Text(trail.title).font(.subheadline.weight(.semibold))
                        ForEach(TrailStamp.allCases) { stamp in
                            let earned = progress.stamps(for: trail).contains(stamp)
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: earned ? stamp.symbol : "circle")
                                    .foregroundStyle(earned ? tint(trail) : Color.secondary)
                                    .frame(width: 24).accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(stamp.title).font(.subheadline.weight(.medium))
                                    Text(stamp.detail).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityValue(earned ? "Earned" : "Not yet earned")
                            .accessibilityIdentifier("trailStamp-\(trail.rawValue)-\(stamp.rawValue)")
                        }
                    }
                }
            }
            .padding(.top, 8)
        } label: {
            let count = ExpeditionTrail.allCases.reduce(0) { $0 + progress.stamps(for: $1).count }
            Label("Field notebook · \(count)/9 stamps", systemImage: "book.closed")
                .font(.headline)
        }
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 18))
        .accessibilityIdentifier("fieldNotebook")
    }


    private func activeTrail(_ run: ExpeditionRun, _ stop: ExpeditionStop) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 7) {
                Text(run.trail.title)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                let statusLayout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 5))
                    : AnyLayout(HStackLayout(spacing: 12))
                statusLayout {
                    Text("Stop \(run.stopIndex + 1) of \(run.trail.stops.count)")
                        .accessibilityIdentifier("expeditionProgress")
                    Label("\(run.supplies) supplies", systemImage: "backpack.fill")
                        .accessibilityIdentifier("expeditionSupplies")
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
            }
            TrailPlate(trail: run.trail, stopIndex: run.stopIndex)
                .frame(height: 72)
                .clipShape(RoundedRectangle(cornerRadius: 16))

            if let find = run.lastFind {
                HStack(spacing: 10) {
                    SpecimenBadge(find: find)
                        .frame(width: 38, height: 38)
                        .accessibilityHidden(true)
                    Text("Found \(find.name)")
                        .font(.subheadline.weight(.semibold))
                }
                .padding(7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(tint(run.trail).opacity(0.14), in: RoundedRectangle(cornerRadius: 13))
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("expeditionNewFind")
            }
            if let narrative = run.narrative { Text(narrative).font(.subheadline).italic().accessibilityIdentifier("trailNarrative") }
            VStack(alignment: .leading, spacing: 4) {
                Text(stop.name).font(.title3.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                Text(run.stopIndex == 0 ? "Pick one way forward." : stop.prompt)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if shownHint == hintKey(run) {
                Label(trailHint(run, stop), systemImage: "lightbulb.fill")
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(tint(run.trail).opacity(0.13), in: RoundedRectangle(cornerRadius: 13))
                    .accessibilityIdentifier("expeditionHintText")
            }
            ForEach(stop.choices) { choice in
                choiceButton(choice, run: run)
            }

            if run.stopIndex == 0 {
                Text("Supplies pay for detours. No timer.")
                    .font(.footnote).foregroundStyle(.secondary)
            } else if run.lastFind == nil && !run.carried.isEmpty {
                Text(run.carried.count == 1 ? "1 find in your pack" : "\(run.carried.count) finds in your pack")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Button {
                store.endOuting(run)
            } label: {
                Label(run.carried.isEmpty ? "Head home" : "Head home with finds", systemImage: "house")
                    .frame(minHeight: 44)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("expeditionReturn")
            .accessibilityHint("End this trip and keep collected finds")
        }
    }

    private func hintKey(_ run: ExpeditionRun) -> String {
        "\(run.id.uuidString)-\(run.stopIndex)"
    }

    private func trailHint(_ run: ExpeditionRun, _ stop: ExpeditionStop) -> String {
        let finds = stop.choices.filter { $0.find != nil }
        let newFinds = finds.filter { choice in
            guard let specimen = choice.find else { return false }
            return !progress.finds.contains(specimen) && !run.carried.contains(specimen)
        }
        if !newFinds.isEmpty && !newFinds.contains(where: { run.canTake($0) }) {
            if stop.choices.contains(where: { $0.supplyChange > 0 }) {
                return "You’re short on supplies for the detour. Refill your pack here and look for a find farther along."
            }
            return "You’re short on supplies for the detour. Take the free route; you can try this spot on another outing."
        }
        if !finds.isEmpty && newFinds.isEmpty {
            return "You already have this kind of find. Saving your supplies may help at another stop."
        }
        if !newFinds.isEmpty && run.stopIndex == run.trail.stops.count - 1 {
            return "This is the last stop. Any supplies left in your pack are yours to spend here."
        }
        if finds.isEmpty {
            return "There’s no specimen at this stop. Take the free path or restock if the trail offers it."
        }
        return "Spend supplies to look for a keepsake, or take the free path and save them. Either choice moves you forward."
    }

    private func choiceButton(_ choice: ExpeditionChoice, run: ExpeditionRun) -> some View {
        let available = run.canTake(choice)
        let highlighted = choice.find != nil && available
        return Button {
            store.chooseOuting(choice, run: run)
        } label: {
            HStack(spacing: 12) {
                if let find = choice.find {
                    SpecimenBadge(find: find)
                        .frame(width: 40, height: 40)
                        .accessibilityHidden(true)
                } else {
                    Image(systemName: choice.supplyChange > 0 ? "backpack.fill" : "figure.walk")
                        .font(.body.weight(.semibold))
                        .frame(width: 40, height: 40)
                        .background(.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 11))
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(choice.title).font(.headline)
                    Text(choiceEffect(choice, supplies: run.supplies))
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(.primary)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .padding(11)
            .background {
                let shape = RoundedRectangle(cornerRadius: 15)
                shape.fill(.background)
                if highlighted { shape.fill(tint(run.trail).opacity(0.18)) }
            }
            .overlay {
                RoundedRectangle(cornerRadius: 15)
                    .strokeBorder(highlighted ? Color.accentColor.opacity(0.75) : Color.secondary.opacity(0.32),
                                  lineWidth: highlighted ? 1.5 : 1)
            }
            .opacity(available ? 1 : 0.68)
        }
        .buttonStyle(.plain)
        .disabled(!available)
        .accessibilityIdentifier("expeditionChoice-\(choice.id)")
    }

    private func recap(_ report: ExpeditionReport) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(report.completed ? "Trail complete" : "Back home",
                  systemImage: report.completed ? "checkmark.seal.fill" : "house.fill")
                .font(.headline)
                .accessibilityIdentifier("expeditionReport")
            Text(report.trail.title).font(.subheadline).foregroundStyle(.secondary)
            if report.newFinds.isEmpty {
                Text("No new specimens this time. Try a different detour on your next trip.")
                    .font(.subheadline)
            } else {
                ForEach(report.newFinds) { find in
                    Label(find.name, systemImage: find.symbol).font(.subheadline.weight(.medium))
                }
            }
            if let stamps = report.newStamps, !stamps.isEmpty {
                Divider()
                Text("New notebook stamps").font(.subheadline.weight(.semibold))
                ForEach(stamps) { stamp in
                    Label(stamp.title, systemImage: stamp.symbol)
                        .font(.subheadline)
                        .accessibilityIdentifier("newTrailStamp-\(stamp.rawValue)")
                }
            }
            if report.completed && progress.stamps(for: report.trail).count == TrailStamp.allCases.count {
                Text("Every stamp on this trail is yours. Take your pal out just for the scenery anytime.")
                    .font(.subheadline)
            }
            if report.xp > 0 { Text("+\(report.xp) XP").font(.caption.weight(.semibold)) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(tint(report.trail).opacity(0.13), in: RoundedRectangle(cornerRadius: 18))
    }

    private var cabinetButton: some View {
        Button { showingCabinet = true } label: {
            HStack {
                Label("Field cabinet", systemImage: "shippingbox")
                Spacer()
                Text("\(progress.finds.count) of \(ExpeditionFind.allCases.count) found")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityIdentifier("expeditionCollection")
    }

    private var cabinet: some View {
        NavigationStack {
            List {
                Section("Habitat display") {
                    Text("Choose a specimen to keep beside your pal, or show the latest discovery.")
                        .font(.subheadline).foregroundStyle(.secondary)
                    if let pinned = progress.displayedFind {
                        Label("Displaying \(pinned.name)", systemImage: "pin.fill")
                            .font(.subheadline)
                        Button("Show latest discovery instead") {
                            if store.pet.displaySpecimen(nil) { store.save() }
                        }
                        .accessibilityIdentifier("displayLatestFind").disabled(store.pet.sleeping)
                    }
                }
                ForEach(ExpeditionTrail.allCases) { trail in
                    Section(trail.title) {
                        ForEach(ExpeditionFind.allCases.filter { $0.trail == trail }) { find in
                            if progress.finds.contains(find) {
                                HStack(alignment: .top, spacing: 12) {
                                    SpecimenBadge(find: find)
                                        .frame(width: 47, height: 45)
                                        .accessibilityHidden(true)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(find.name).font(.headline)
                                        Text(find.note).font(.subheadline).foregroundStyle(.secondary)
                                    }
                                }
                                .accessibilityElement(children: .combine)
                                .accessibilityIdentifier("expeditionSpecimen-\(find.rawValue)")
                                Button {
                                    if store.pet.displaySpecimen(find) {
                                        store.message = "Let's keep \(find.name) close!"
                                        store.save()
                                    }
                                } label: {
                                    Label(progress.displayedFind == find ? "Displayed at home" : "Display at home",
                                          systemImage: progress.displayedFind == find ? "pin.fill" : "pin")
                                }
                                .disabled(progress.displayedFind == find || store.pet.sleeping)
                                .accessibilityIdentifier("displaySpecimen-\(find.rawValue)")
                            } else {
                                Label("Not yet found", systemImage: "lock")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Field cabinet")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showingCabinet = false }
                }
            }
        }
    }


    private func choiceEffect(_ choice: ExpeditionChoice, supplies: Int) -> String {
        if choice.supplyChange < 0 {
            let count = -choice.supplyChange
            let quantity = "\(count) \(count == 1 ? "supply" : "supplies")"
            guard supplies >= count else { return "Needs \(quantity) · Not enough" }
            return "Use \(quantity)" + (choice.find.map { " · Find \($0.name.lowercased())" } ?? "")
        }
        if choice.supplyChange > 0 {
            let count = min(choice.supplyChange, ExpeditionRun.maxSupplies - supplies)
            return count == 0 ? "Pack already full" : "Gain \(count) \(count == 1 ? "supply" : "supplies")"
        }
        return "Save your supplies"
    }

    private func tint(_ trail: ExpeditionTrail) -> Color {
        switch trail {
        case .creek: .mint
        case .bluff: .orange
        case .cove: .cyan
        }
    }
}


/// Small, original field-guide illustrations: one distinct scene per trail.
struct TrailPlate: View {
    let trail: ExpeditionTrail
    var stopIndex: Int? = nil

    private func tone(_ r: Double, _ g: Double, _ b: Double) -> Color {
        Color(red: r, green: g, blue: b)
    }

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            func point(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: w * x, y: h * y) }
            func oval(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> Path {
                Path(ellipseIn: CGRect(x: w * x, y: h * y, width: w * width, height: h * height))
            }
            func fill(_ coords: [(Double, Double)], _ color: Color) {
                var p = Path()
                p.addLines(coords.map { point($0.0, $0.1) })
                p.closeSubpath()
                context.fill(p, with: .color(color))
            }
            func stroke(_ coords: [(Double, Double)], _ color: Color, _ width: CGFloat = 1) {
                var p = Path()
                p.addLines(coords.map { point($0.0, $0.1) })
                context.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
            }

            let sky: [Color]
            let sun: Color
            switch trail {
            case .creek: sky = [tone(0.73, 0.84, 0.73), tone(0.98, 0.91, 0.65)]; sun = tone(1, 0.95, 0.69)
            case .bluff: sky = [tone(0.88, 0.60, 0.46), tone(1, 0.83, 0.58)]; sun = tone(1, 0.91, 0.70)
            case .cove: sky = [tone(0.58, 0.76, 0.84), tone(0.93, 0.88, 0.74)]; sun = tone(1, 0.95, 0.80)
            }
            context.fill(Path(CGRect(origin: .zero, size: size)),
                         with: .linearGradient(Gradient(colors: sky), startPoint: .zero, endPoint: point(0.8, 1)))
            let disc = min(h * 0.35, w * 0.19)
            context.fill(Path(ellipseIn: CGRect(x: w * 0.77, y: h * 0.11, width: disc, height: disc)),
                         with: .color(sun.opacity(0.9)))

            switch trail {
            case .creek:
                fill([(0, 0.47), (0.19, 0.35), (0.38, 0.48), (0.61, 0.37), (0.83, 0.44),
                      (1, 0.35), (1, 1), (0, 1)], tone(0.45, 0.62, 0.42))
                fill([(0, 0.60), (0.22, 0.48), (0.41, 0.58), (0.71, 0.46), (1, 0.56),
                      (1, 1), (0, 1)], tone(0.21, 0.44, 0.34))
                fill([(0.56, 0.52), (0.46, 0.67), (0.62, 0.77), (0.40, 1), (0.70, 1),
                      (0.77, 0.75), (0.59, 0.65), (0.66, 0.52)], tone(0.46, 0.72, 0.72))
                for k in 0..<5 {
                    let y = 0.70 + Double(k) * 0.058
                    let x = 0.53 + Double(k % 2) * 0.06
                    stroke([(x, y), (x + 0.07, y + 0.01)], .white.opacity(0.55))
                }
                for k in 0..<13 {
                    let x = 0.025 + Double(k) * 0.028
                    let y = 0.77 + Double(k % 4) * 0.052
                    stroke([(x, y), (x + 0.007, y - 0.12), (x - 0.012, y - 0.17)],
                           tone(0.95, 0.81, 0.48).opacity(0.76))
                }
            case .bluff:
                fill([(0, 0.59), (0.15, 0.41), (0.31, 0.45), (0.42, 0.31), (0.55, 0.48),
                      (0.67, 0.40), (0.76, 0.58), (1, 0.47), (1, 1), (0, 1)], tone(0.68, 0.42, 0.35))
                fill([(0, 0.47), (0.25, 0.40), (0.37, 0.45), (0.44, 0.68), (0.6, 0.75),
                      (0.77, 0.70), (1, 0.77), (1, 1), (0, 1)], tone(0.52, 0.29, 0.25))
                for k in 0..<4 {
                    let y = 0.56 + Double(k) * 0.09
                    stroke([(0, y + 0.07), (0.17, y), (0.31, y + 0.035), (0.44, y + 0.13)],
                           tone(1, 0.78, 0.47).opacity(0.58), 1.3)
                }
                fill([(0.42, 1), (0.61, 0.8), (0.77, 0.72), (0.87, 0.73), (0.72, 0.84),
                      (0.61, 1)], tone(0.85, 0.62, 0.39))
            case .cove:
                fill([(0, 0.54), (0.22, 0.44), (0.41, 0.47), (0.60, 0.56), (1, 0.50), (1, 1), (0, 1)],
                     tone(0.26, 0.57, 0.63))
                fill([(0, 0.82), (0.14, 0.75), (0.30, 0.78), (0.49, 0.93), (0.71, 0.94),
                      (1, 0.83), (1, 1), (0, 1)], tone(0.88, 0.72, 0.51))
                stroke([(0, 0.81), (0.14, 0.74), (0.31, 0.77), (0.49, 0.92), (0.71, 0.93), (1, 0.82)],
                       .white.opacity(0.83), 1.5)
                for k in 0..<8 {
                    let x = 0.12 + Double(k) * 0.105
                    let y = 0.59 + Double(k % 3) * 0.07
                    stroke([(x, y), (x + 0.047, y - 0.012), (x + 0.066, y - 0.008)],
                           .white.opacity(0.43))
                }
                for k in 0..<7 {
                    let x = 0.05 + Double(k) * 0.050
                    context.fill(oval(x, 0.90 + Double(k % 3) * 0.023, 0.022, 0.034),
                                 with: .color(tone(0.34, 0.45, 0.43)))
                }
            }

            // The route visibly advances: a warm marker and four waypoints move
            // across the illustrated landscape as the current stop changes.
            if let stopIndex {
                for index in 0..<4 {
                    let x = 0.16 + Double(index)*0.225
                    let y = 0.82 - Double(index%2)*0.055
                    let radius = min(w,h) * (index == stopIndex ? 0.034 : 0.017)
                    let center = point(x,y)
                    let marker = Path(ellipseIn: CGRect(x:center.x-radius,y:center.y-radius,width:2*radius,height:2*radius))
                    context.fill(marker,with:.color(index <= stopIndex ? tone(1,0.85,0.47) : .white.opacity(0.6)))
                    context.stroke(marker,with:.color(.black.opacity(0.45)),lineWidth:1)
                }
            }
            for k in 0..<210 {
                let x = Double((k * 73) % 401) / 404
                let y = Double((k * 157) % 383) / 386
                context.fill(oval(x, y, 1 / Double(w), 1 / Double(h)),
                             with: .color(k.isMultiple(of: 3) ? .white.opacity(0.20) : .black.opacity(0.08)))
            }
        }
        .accessibilityHidden(true)
    }
}

struct SpecimenBadge: View {
    let find: ExpeditionFind

    private var pigment: Color {
        switch find.trail {
        case .creek: Color(red: 0.11, green: 0.43, blue: 0.38)
        case .bluff: Color(red: 0.58, green: 0.28, blue: 0.16)
        case .cove: Color(red: 0.14, green: 0.36, blue: 0.53)
        }
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(red: 0.96, green: 0.92, blue: 0.81))
            Ellipse().fill(pigment.opacity(0.24)).frame(width: 30, height: 8)
                .offset(y: 10)
            RoundedRectangle(cornerRadius: 9)
                .fill(LinearGradient(colors: [pigment.opacity(0.64), pigment],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(RoundedRectangle(cornerRadius: 9).stroke(.white.opacity(0.44), lineWidth: 1))
                .rotationEffect(.degrees(-11))
                .frame(width: 28, height: 26)
            Image(systemName: find.symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
        }
    }
}
