import SwiftUI

struct ExpeditionView: View {
    @EnvironmentObject private var store: PetStore
    @State private var showingCabinet = false
    private var progress: ExpeditionProgress { store.pet.expeditions ?? ExpeditionProgress() }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                intro
                if let run = progress.active, let stop = run.nextStop {
                    activeTrail(run, stop)
                } else {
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
                        emblem(trail.symbol, color: tint(trail))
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
                    if store.pet.takeExpeditionChoice(choice.id, runID: run.id, stopIndex: run.stopIndex) {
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
                                    emblem(find.symbol, color: tint(trail))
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
