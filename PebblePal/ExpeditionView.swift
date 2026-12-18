import SwiftUI

struct ExpeditionView: View {
    @EnvironmentObject private var store: PetStore
    @State private var showingCabinet = false
    private var progress: ExpeditionProgress { store.pet.expeditions ?? ExpeditionProgress() }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let run = progress.active, let stop = run.nextStop {
                    TrailPlate(trail: run.trail)
                        .frame(height: 122)
                        .clipShape(RoundedRectangle(cornerRadius: 22))
                    activeTrail(run, stop)
                } else {
                    intro
                    if let report = progress.report { recap(report) }
                    trailPicker
                }
                cabinetButton
            }
            .frame(maxWidth: 620)
            .padding(20)
            .frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Expeditions")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingCabinet) { cabinet }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 7) {
            Label("Field trips", systemImage: "map")
                .font(.title2.weight(.bold))
                .accessibilityAddTraits(.isHeader)
            Text("Pick a trail, spend pack supplies on detours, and bring home finds for your cabinet. There’s no clock. You can leave and come back anytime.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var trailPicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Choose a trail")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            ForEach(ExpeditionTrail.allCases) { trail in
                Button {
                    if store.pet.startExpedition(trail) {
                        store.message = "Off to \(trail.title)!"
                        store.save()
                    }
                } label: {
                    HStack(spacing: 14) {
                        TrailPlate(trail: trail)
                            .frame(width: 66, height: 53)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(trail.title).font(.headline)
                            Text(trail.detail).font(.subheadline).foregroundStyle(.secondary)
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
                .accessibilityHint("Start this trail with six supplies")
            }
        }
    }

    private func activeTrail(_ run: ExpeditionRun, _ stop: ExpeditionStop) -> some View {
        VStack(alignment: .leading, spacing: 15) {
            VStack(alignment: .leading, spacing: 10) {
                Label(run.trail.title, systemImage: run.trail.symbol)
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Text("Stop \(run.stopIndex + 1) of \(run.trail.stops.count)")
                    .font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                    .accessibilityIdentifier("expeditionProgress")
                Label("\(run.supplies) supplies", systemImage: "backpack.fill")
                    .font(.subheadline.weight(.semibold))
                    .accessibilityIdentifier("expeditionSupplies")
                ProgressView(value: Double(run.supplies), total: Double(ExpeditionRun.maxSupplies))
                    .tint(tint(run.trail)).accessibilityHidden(true)
                if let find = run.lastFind {
                    Label("Packed: \(find.name)", systemImage: find.symbol)
                        .font(.subheadline.weight(.semibold))
                        .accessibilityIdentifier("expeditionNewFind")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(tint(run.trail).opacity(0.13), in: RoundedRectangle(cornerRadius: 18))

            VStack(alignment: .leading, spacing: 6) {
                Text(stop.name).font(.headline).accessibilityAddTraits(.isHeader)
                Text(stop.prompt).font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(stop.choices) { choice in
                Button {
                    let hadFind = choice.find.map { progress.finds.contains($0) || run.carried.contains($0) } ?? false
                    if store.pet.takeExpeditionChoice(choice.id, runID: run.id, stopIndex: run.stopIndex) {
                        store.playCue(choice.find != nil && !hadFind ? .discovery : .play)
                        if let report = store.pet.expeditions?.report, store.pet.expeditions?.active == nil {
                            store.message = report.newFinds.isEmpty ? "Home from \(run.trail.title)." : "New finds in the field cabinet!"
                        }
                        store.save()
                    }
                } label: {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(choice.title).font(.headline)
                        Text(choiceEffect(choice, supplies: run.supplies))
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .padding(13)
                    .background(.background, in: RoundedRectangle(cornerRadius: 15))
                    .opacity(run.canTake(choice) ? 1 : 0.60)
                }
                .buttonStyle(.plain)
                .disabled(!run.canTake(choice))
                .accessibilityIdentifier("expeditionChoice-\(choice.id)")
            }

            if !run.carried.isEmpty {
                Text("In your pack: " + run.carried.map(\.name).joined(separator: ", "))
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            Button {
                if store.pet.returnFromExpedition(runID: run.id) {
                    store.message = "Home again."
                    store.save()
                }
            } label: {
                Label("Head home", systemImage: "house")
                    .frame(minHeight: 44)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("expeditionReturn")
            .accessibilityHint("End this trip and keep collected finds")
        }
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
        let effect: String
        if choice.supplyChange < 0 {
            effect = "Costs \(-choice.supplyChange) supplies"
            if supplies + choice.supplyChange < 0 { return effect + " · Not enough in your pack" }
        } else if choice.supplyChange > 0 {
            let real = min(choice.supplyChange, ExpeditionRun.maxSupplies - supplies)
            effect = real == 0 ? "Supply pack is full" : "Restock \(real) \(real == 1 ? "supply" : "supplies")"
        } else {
            effect = "No supplies used"
        }
        return effect + (choice.find.map { " · " + $0.name } ?? "")
    }

    private func emblem(_ symbol: String, color: Color) -> some View {
        Image(systemName: symbol)
            .font(.title3)
            .foregroundStyle(.primary)
            .frame(width: 43, height: 43)
            .background(color.opacity(0.17), in: RoundedRectangle(cornerRadius: 12))
            .accessibilityHidden(true)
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
private struct TrailPlate: View {
    let trail: ExpeditionTrail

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
