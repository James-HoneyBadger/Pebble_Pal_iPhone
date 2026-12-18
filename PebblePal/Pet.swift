import Foundation

enum Care: String, CaseIterable, Codable {
    case feed = "Feed", pet = "Pet", polish = "Polish", sleep = "Sleep", talk = "Talk", walk = "Walk", music = "Music"
    var icon: String {
        switch self {
        case .feed: "fork.knife"
        case .pet: "hand.raised.fill"
        case .polish: "sparkles"
        case .sleep: "moon.stars.fill"
        case .talk: "bubble.left.fill"
        case .walk: "figure.walk"
        case .music: "music.note"
        }
    }
}
struct Snack: Identifiable {
    let id: String
    let fullness, happiness, energy, level: Int
    static let all = [
        Snack(id: "Pebbles", fullness: 15, happiness: 3, energy: 0, level: 1),
        Snack(id: "Gravel", fullness: 20, happiness: 5, energy: 0, level: 1),
        Snack(id: "Quartz Flakes", fullness: 12, happiness: 10, energy: 5, level: 1),
        Snack(id: "Limestone", fullness: 25, happiness: 4, energy: 0, level: 1),
        Snack(id: "Geode Slice", fullness: 10, happiness: 15, energy: 10, level: 1),
        Snack(id: "Lava Cake", fullness: 20, happiness: 20, energy: 5, level: 6),
        Snack(id: "Diamond Dust", fullness: 8, happiness: 25, energy: 15, level: 12),
        Snack(id: "Stardust", fullness: 15, happiness: 30, energy: 20, level: 18)]
}
struct JournalEntry: Codable, Identifiable {
    var id = UUID()
    var date: Date
    var text: String
}

enum ExpeditionFind: String, CaseIterable, Codable, Identifiable {
    case riverGlass, willowSeed, slateArrow, moonStone
    case sunFlake, ironRose, lichenPrint, thunderEgg
    case pearlShell, blueGlass, saltStar, fossilFan

    var id: Self { self }
    var trail: ExpeditionTrail {
        switch self {
        case .riverGlass, .willowSeed, .slateArrow, .moonStone: .creek
        case .sunFlake, .ironRose, .lichenPrint, .thunderEgg: .bluff
        case .pearlShell, .blueGlass, .saltStar, .fossilFan: .cove
        }
    }
    var name: String {
        switch self {
        case .riverGlass: "River glass"
        case .willowSeed: "Willow seed"
        case .slateArrow: "Arrow slate"
        case .moonStone: "Moon pebble"
        case .sunFlake: "Sunlit mica"
        case .ironRose: "Iron rose"
        case .lichenPrint: "Lichen print"
        case .thunderEgg: "Thunder egg"
        case .pearlShell: "Pearl shell"
        case .blueGlass: "Blue beach glass"
        case .saltStar: "Salt star"
        case .fossilFan: "Fossil fan"
        }
    }
    var symbol: String {
        switch self {
        case .riverGlass: "drop.fill"
        case .willowSeed: "leaf.fill"
        case .slateArrow: "arrow.up.right"
        case .moonStone: "moon.fill"
        case .sunFlake: "sun.max.fill"
        case .ironRose: "seal.fill"
        case .lichenPrint: "tree.fill"
        case .thunderEgg: "bolt.circle.fill"
        case .pearlShell: "circle.inset.filled"
        case .blueGlass: "diamond.fill"
        case .saltStar: "star.fill"
        case .fossilFan: "fan.fill"
        }
    }
    var note: String {
        switch self {
        case .riverGlass: "Smoothed on every side by the running water."
        case .willowSeed: "A tiny traveler caught in the reeds."
        case .slateArrow: "A flake of slate shaped like a tiny arrow."
        case .moonStone: "Pale and cool, even in the afternoon sun."
        case .sunFlake: "Paper-thin mica that catches the light."
        case .ironRose: "Rust-red crystals folded like petals."
        case .lichenPrint: "A loose chip with a map of little green islands."
        case .thunderEgg: "Plain grey outside, a fine band of color within."
        case .pearlShell: "A shell fragment with a soft pink sheen."
        case .blueGlass: "A bottle fragment rounded by the tides."
        case .saltStar: "A spray of little crystals dried in the sun."
        case .fossilFan: "Ribs of an ancient shell pressed into stone."
        }
    }
}

struct ExpeditionChoice: Identifiable {
    let id: String
    let title: String
    let supplyChange: Int
    let find: ExpeditionFind?
    init(_ id: String, _ title: String, _ supplyChange: Int, _ find: ExpeditionFind? = nil) {
        self.id = id
        self.title = title
        self.supplyChange = supplyChange
        self.find = find
    }
}

struct ExpeditionStop {
    let name: String
    let prompt: String
    let choices: [ExpeditionChoice]
    init(_ name: String, _ prompt: String, _ choices: ExpeditionChoice...) {
        self.name = name
        self.prompt = prompt
        self.choices = choices
    }
}

enum ExpeditionTrail: String, CaseIterable, Codable, Identifiable {
    case creek, bluff, cove

    var id: Self { self }
    var title: String {
        switch self {
        case .creek: "Willow Creek"
        case .bluff: "Copper Bluff"
        case .cove: "Driftwood Cove"
        }
    }
    var symbol: String {
        switch self {
        case .creek: "leaf.fill"
        case .bluff: "mountain.2.fill"
        case .cove: "water.waves"
        }
    }
    var detail: String {
        switch self {
        case .creek: "Footbridges, quiet reeds, and water-worn stones."
        case .bluff: "A sunny climb with little seams of color."
        case .cove: "Tide pools and the treasures the sea leaves behind."
        }
    }
    var stops: [ExpeditionStop] {
        switch self {
        case .creek:
            [
                ExpeditionStop("The footbridge", "Something glints below the old boards. The riverbank stays dry.",
                               ExpeditionChoice("bridge", "Look under the bridge", -2, .riverGlass),
                               ExpeditionChoice("bank", "Follow the bank", 0)),
                ExpeditionStop("The reed bed", "The reed tops nod in the breeze. There’s a clean spring on the far side.",
                               ExpeditionChoice("reeds", "Part the reeds", -2, .willowSeed),
                               ExpeditionChoice("spring", "Top up at the spring", 1)),
                ExpeditionStop("Slate crossing", "Little chips of slate poke out of the shallows. A warm log makes a good break.",
                               ExpeditionChoice("slate", "Step across the slate", -3, .slateArrow),
                               ExpeditionChoice("rest", "Rest on the log", 2)),
                ExpeditionStop("The willow bend", "A pale pebble lies just past the bend. The meadow path goes straight home.",
                               ExpeditionChoice("bend", "Wade around the bend", -3, .moonStone),
                               ExpeditionChoice("meadow", "Take the meadow path", 0))
            ]
        case .bluff:
            [
                ExpeditionStop("The bright slope", "Mica flashes on the steep slope; the low trail stays shaded.",
                               ExpeditionChoice("mica", "Climb to the mica seam", -3, .sunFlake),
                               ExpeditionChoice("shade", "Stay in the shade", 1)),
                ExpeditionStop("Red outcrop", "Rusty flower shapes show in a crack. The broad ledge is easier going.",
                               ExpeditionChoice("outcrop", "Look in the red crack", -3, .ironRose),
                               ExpeditionChoice("ledge", "Follow the broad ledge", 0)),
                ExpeditionStop("Lichen shelf", "A loose chip has a lichen pattern. You can also stop for lunch.",
                               ExpeditionChoice("lichen", "Pick up the loose chip", -1, .lichenPrint),
                               ExpeditionChoice("lunch", "Stop for lunch", 3)),
                ExpeditionStop("The high ridge", "A broken thunder egg sits beside the ridge path. The low route is clear.",
                               ExpeditionChoice("ridge", "Visit the high ridge", -4, .thunderEgg),
                               ExpeditionChoice("low", "Take the low route", 0))
            ]
        case .cove:
            [
                ExpeditionStop("Shell line", "The shore curves toward a line of shells. Driftwood makes a shorter crossing.",
                               ExpeditionChoice("shells", "Look along the shell line", -1, .pearlShell),
                               ExpeditionChoice("timber", "Cross at the driftwood", 0)),
                ExpeditionStop("The tide pool", "A sliver of blue rests underwater. The little beach behind you is sheltered.",
                               ExpeditionChoice("pool", "Peer into the tide pool", -3, .blueGlass),
                               ExpeditionChoice("beach", "Rest on the beach", 2)),
                ExpeditionStop("Salt rocks", "Salt has dried to stars on a warm ledge. The rocks below are easier.",
                               ExpeditionChoice("salt", "Climb to the salt ledge", -2, .saltStar),
                               ExpeditionChoice("lowrocks", "Follow the low rocks", 1)),
                ExpeditionStop("Fossil point", "A fossil fan is visible across the sandbar; the dunes lead back without a detour.",
                               ExpeditionChoice("sandbar", "Cross the sandbar", -4, .fossilFan),
                               ExpeditionChoice("dunes", "Walk home through the dunes", 0))
            ]
        }
    }
}

struct ExpeditionRun: Codable {
    static let startingSupplies = 6
    static let maxSupplies = 7

    var id = UUID()
    var trail: ExpeditionTrail
    var stopIndex = 0
    var supplies = startingSupplies
    var carried: [ExpeditionFind] = []
    var lastFind: ExpeditionFind?

    var nextStop: ExpeditionStop? {
        let stops = trail.stops
        return stops.indices.contains(stopIndex) ? stops[stopIndex] : nil
    }
    func canTake(_ choice: ExpeditionChoice) -> Bool { supplies + choice.supplyChange >= 0 }
    var isValid: Bool {
        nextStop != nil && (0...Self.maxSupplies).contains(supplies) &&
        carried.count <= stopIndex && Set(carried).count == carried.count &&
        carried.allSatisfy { $0.trail == trail } &&
        (lastFind.map { carried.last == $0 } ?? true)
    }
}

// A notebook stamp is a voluntary route goal, not a daily obligation.
enum TrailStamp: String, CaseIterable, Codable, Identifiable {
    case curious, cozy, farthest
    var id: Self { self }
    var title: String {
        switch self {
        case .curious: "Curious traveler"
        case .cozy: "Easy does it"
        case .farthest: "The scenic way"
        }
    }
    var detail: String {
        switch self {
        case .curious: "Finish with at least two specimens in your pack."
        case .cozy: "Finish with at least five supplies to spare."
        case .farthest: "Collect the specimen at the final stop and finish."
        }
    }
    var symbol: String {
        switch self {
        case .curious: "binoculars.fill"
        case .cozy: "cup.and.saucer.fill"
        case .farthest: "flag.fill"
        }
    }
    func earned(on run: ExpeditionRun) -> Bool {
        switch self {
        case .curious: run.carried.count >= 2
        case .cozy: run.supplies >= 5
        case .farthest: run.trail.stops.last?.choices.compactMap(\.find).contains(where: { run.carried.contains($0) }) == true
        }
    }
}

struct ExpeditionReport: Codable {
    var trail: ExpeditionTrail
    var completed: Bool
    var newFinds: [ExpeditionFind]
    var xp: Int
    var newStamps: [TrailStamp]? = nil
}

struct ExpeditionProgress: Codable {
    var active: ExpeditionRun?
    var finds: Set<ExpeditionFind> = []
    var finishedTrails: Set<ExpeditionTrail> = []
    var lastFind: ExpeditionFind?
    var report: ExpeditionReport?
    // Optional keys preserve existing V2 candidates and original V1 saves.
    var stamps: [ExpeditionTrail: Set<TrailStamp>]? = nil
    var displayedFind: ExpeditionFind? = nil

    func stamps(for trail: ExpeditionTrail) -> Set<TrailStamp> { stamps?[trail] ?? [] }
    var isValid: Bool {
        guard active?.isValid != false, lastFind.map({ finds.contains($0) }) != false else { return false }
        guard displayedFind.map({ finds.contains($0) }) != false,
              stamps?.allSatisfy({ finishedTrails.contains($0.key) }) != false else { return false }
        guard let report else { return true }
        if let earned = report.newStamps {
            guard Set(earned).count == earned.count,
                  earned.isEmpty || (report.completed && Set(earned).isSubset(of: stamps(for: report.trail))) else { return false }
        }
        return (0...26).contains(report.xp) && Set(report.newFinds).count == report.newFinds.count &&
            report.newFinds.allSatisfy { $0.trail == report.trail && finds.contains($0) }
    }
}

enum MosaicSize: String, CaseIterable, Codable, Identifiable {
    case gentle, meadow, garden
    var id: Self { self }
    var rows: Int { self == .gentle ? 3 : self == .meadow ? 4 : 5 }
    var halfWidth: Int { self == .gentle ? 2 : 3 }
    var title: String {
        switch self {
        case .gentle: "Little"
        case .meadow: "Meadow"
        case .garden: "Garden"
        }
    }
}

// Each row reflects a fixed arrangement across the center line.
struct PebbleMosaic: Codable {
    var id = UUID()
    let size: MosaicSize
    let target: UInt32
    var placed: UInt32 = 0
    var cellCount: Int { size.rows * size.halfWidth }
    var mask: UInt32 { (1 << cellCount) - 1 }
    var solved: Bool { placed == target }
    var isValid: Bool { target > 0 && target <= mask && placed <= mask }

    init(size: MosaicSize, seed: UInt64) {
        self.size = size
        var state = seed
        var bits: UInt32 = 0
        for row in 0..<size.rows {
            // A tiny deterministic generator, so patterns can be tested.
            state = state &* 6364136223846793005 &+ 1442695040888963407
            let rowMask = UInt32((1 << size.halfWidth) - 1)
            let rowBits = UInt32(truncatingIfNeeded: state >> 32) & rowMask
            let nonempty = rowBits == 0 ? UInt32(1 << (row % size.halfWidth)) : rowBits
            bits |= nonempty << (row * size.halfWidth)
        }
        target = bits
    }
    func hasTarget(_ row: Int, _ col: Int) -> Bool {
        guard (0..<size.rows).contains(row), (0..<size.halfWidth).contains(col) else { return false }
        // The right half is read from the center outward on both sides.
        return target & (1 << (row * size.halfWidth + col)) != 0
    }
    func hasStone(_ row: Int, _ col: Int) -> Bool {
        guard (0..<size.rows).contains(row), (0..<size.halfWidth).contains(col) else { return false }
        return placed & (1 << (row * size.halfWidth + col)) != 0
    }
    mutating func toggle(_ row: Int, _ col: Int) -> Bool {
        guard !solved, (0..<size.rows).contains(row), (0..<size.halfWidth).contains(col) else { return false }
        placed ^= 1 << (row * size.halfWidth + col)
        return true
    }
}

struct Pet: Codable {
    var name = "Rocky"
    var happiness = 80.0, fullness = 70.0, energy = 100.0, cleanliness = 90.0, bond = 10.0
    var xp = 0, level = 1, streak = 1, wins = 0, games = 0
    var sleeping = false
    var skin = "Granite", accessory = "None", scene = "Meadow"
    var created = Date(), updated = Date(), lastVisit = Date()
    var counts: [String: Int] = [:]
    var journal: [JournalEntry] = []
    // The optional key keeps original v1 JSON saves readable without migration.
    var expeditions: ExpeditionProgress?
    var mosaic: PebbleMosaic?
    var mosaicsFinished: Int?
    var lastExpeditionFind: ExpeditionFind? { expeditions?.lastFind }
    var habitatFind: ExpeditionFind? { expeditions?.displayedFind ?? lastExpeditionFind }
    var neededXP: Int { 30 + level * 20 }
    var age: Int { max(0, Calendar.current.dateComponents([.day], from: created, to: Date()).day ?? 0) }
    var interactions: Int { counts.values.reduce(0,+) }
    var trophies: [String] {
        var a: [String] = []
        if interactions > 0 { a.append("First hello") }
        if (mosaicsFinished ?? 0) >= 1 { a.append("Little mosaic maker") }
        if (mosaicsFinished ?? 0) >= 10 { a.append("Mosaic gardener") }
        if counts["Feed", default: 0] >= 10 { a.append("Rock chef") }
        if counts["Polish", default: 0] >= 10 { a.append("Shining star") }
        if bond >= 90 { a.append("Best friends") }
        if level >= 5 { a.append("Growing up") }
        if wins >= 5 { a.append("Game champion") }
        if streak >= 7 { a.append("One week together") }
        if !(expeditions?.finds.isEmpty ?? true) { a.append("First field find") }
        if expeditions?.finishedTrails.count == ExpeditionTrail.allCases.count { a.append("Trail friend") }
        if expeditions?.finds.count == ExpeditionFind.allCases.count { a.append("Full field cabinet") }
        if ExpeditionTrail.allCases.allSatisfy({ expeditions?.stamps(for: $0).count == TrailStamp.allCases.count }) {
            a.append("Field notebook complete")
        }
        return a
    }
    mutating func advance(to now: Date = Date()) {
        // A visit is a welcome, not a deadline. Absence is bounded, never
        // lowers bond, and cannot take a healthy pal below its care floors.
        let hours = min(6, max(0, now.timeIntervalSince(updated) / 3600))
        guard hours > 0 else { return }
        func reduced(_ value: Double, at rate: Double, floor: Double) -> Double {
            min(value, max(floor, value - hours * rate))
        }
        if sleeping {
            energy += hours * 120
            fullness = reduced(fullness, at: 2, floor: 35)
        } else {
            happiness = reduced(happiness, at: 4, floor: 40)
            fullness = reduced(fullness, at: 4.8, floor: 35)
            energy = reduced(energy, at: 3.5, floor: 30)
            cleanliness = reduced(cleanliness, at: 2.5, floor: 45)
        }
        clamp()
        updated = now
    }
    mutating func visit(_ now: Date = Date()) {
        advance(to: now)
        let c = Calendar.current
        let days = c.dateComponents([.day], from: c.startOfDay(for: lastVisit), to: c.startOfDay(for: now)).day ?? 0
        if days > 0 { streak = days == 1 ? streak + 1 : 1; lastVisit = now }
    }
    mutating func clamp() {
        happiness = min(100,max(0,happiness)); fullness = min(100,max(0,fullness))
        energy = min(100,max(0,energy)); cleanliness = min(100,max(0,cleanliness)); bond = min(100,max(0,bond))
    }
    mutating func reward(_ amount: Int) {
        xp += amount
        while xp >= neededXP { xp -= neededXP; level += 1; record("Reached level \(level)!") }
    }
    mutating func record(_ text: String) {
        journal.insert(JournalEntry(date: Date(), text: text), at: 0)
        if journal.count > 150 { journal.removeLast(journal.count - 150) }
    }
    // Familiarity changes the words, not the rewards or care requirements.
    func greeting(after now: Date = Date()) -> String {
        if sleeping { return "Shh… dreaming of little adventures." }
        if bond >= 60 { return "There you are, my favorite traveling companion." }
        if Calendar.current.isDate(lastVisit, inSameDayAs: now), interactions > 0 {
            return "A little more time together sounds lovely."
        }
        return "Hello, friend!"
    }

    private func palLine(_ action: Care, snack: Snack? = nil) -> String {
        let lines: [String]
        switch action {
        case .feed:
            lines = ["Yum! \(snack?.id ?? "A snack")!", "A little crunch goes a long way.", "A very fine snack indeed."]
        case .pet:
            if sleeping { lines = ["Zzz… cozy.", "Mmm. Safe and sound.", "Dreaming of sunny rocks."] }
            else if bond >= 60 { lines = ["My favorite human.", "Best part of my day.", "You make this little rock feel big."] }
            else { lines = ["You're my favorite human.", "A little pat, a big smile.", "That's the spot!"] }
        case .polish:
            lines = ["Look at me sparkle!", "Shiny enough to catch the sun.", "A pebble can have a good hair day too."]
        case .sleep:
            lines = sleeping ? ["Sweet dreams…", "Off to the land of soft moss.", "Goodnight, my friend."] :
                ["Good morning!", "What a lovely rest.", "Ready to rock again."]
        case .talk:
            if let find = habitatFind {
                lines = ["Remember finding \(find.name.lowercased())? I do.", "Let's make another little memory.", "I'm listening."]
            } else if scene == "Beach" {
                lines = ["The waves have stories too.", "I'm listening.", "Life is pretty solid."]
            } else if scene == "Space" {
                lines = ["Even the stars look like tiny pebbles.", "I'm listening.", "Do you think the moon misses its rocks?"]
            } else {
                lines = ["Rock on!", "I'm listening.", "Life is pretty solid."]
            }
        case .walk:
            lines = ["That was a lovely walk!", "The little things are the best things.", "A new view with my favorite friend."]
        case .music:
            lines = ["Rock and roll!", "That melody feels like home.", "A tune for two."]
        }
        return lines[max(0, counts[action.rawValue, default: 0]) % lines.count]
    }

    mutating func startMosaic(_ size: MosaicSize, seed: UInt64 = UInt64.random(in: .min ... .max)) {
        mosaic = PebbleMosaic(size: size, seed: seed)
    }

    @discardableResult
    mutating func toggleMosaic(id: UUID, row: Int, col: Int) -> Bool {
        guard var board = mosaic, board.id == id, board.toggle(row, col) else { return false }
        mosaic = board
        if board.solved {
            mosaicsFinished = min(1_000_000, (mosaicsFinished ?? 0) + 1)
            happiness += 6
            bond += 2
            reward(8)
            clamp()
            record("Made a little mosaic together.")
        }
        return true
    }

    mutating func care(_ action: Care, snack: Snack? = nil) -> String {
        advance()
        if sleeping && action != .sleep && action != .pet { return "Zzz… wake me later." }
        if action == .walk && energy < 15 { return "Too tired for a walk. Nap time?" }
        if action == .music && energy < 5 { return "A little rest first?" }
        var message: String
        switch action {
        case .feed:
            guard let snack, level >= snack.level else { return "That snack is not unlocked yet." }
            fullness += Double(snack.fullness); happiness += Double(snack.happiness); energy += Double(snack.energy); cleanliness -= 3; bond += 2
            reward(5 + snack.happiness / 5); message = "Yum! \(snack.id)!"
        case .pet: happiness += sleeping ? 0 : 10; bond += sleeping ? 1 : 5; reward(4); message = "You're my favorite human."
        case .polish: cleanliness += 25; happiness += 8; bond += 3; reward(4); message = "Look at me sparkle!"
        case .sleep: sleeping.toggle(); if sleeping { reward(3) }; message = sleeping ? "Sweet dreams…" : "Good morning!"
        case .talk: happiness += 5; bond += 4; reward(3); message = ["Rock on!", "I'm listening.", "Life is pretty solid."].randomElement()!
        case .walk: energy -= 12; happiness += 10; bond += 4; fullness -= 5; reward(6); message = "That was a lovely walk!"
        case .music: happiness += 12; energy -= 5; bond += 3; reward(4); message = "Rock and roll!"
        }
        message = palLine(action, snack: snack)
        counts[action.rawValue, default: 0] += 1; clamp(); record(message); return message
    }
    mutating func play(win: Bool) -> Bool {
        advance()
        guard !sleeping, energy >= 10 else { return false }
        games += 1; if win { wins += 1 }
        energy -= 5; happiness += win ? 12 : 6; bond += 3; reward(win ? 10 : 5); clamp()
        record(win ? "Won a game!" : "Played a game."); return true
    }
}


extension Pet {
    @discardableResult
    mutating func startExpedition(_ trail: ExpeditionTrail) -> Bool {
        var progress = expeditions ?? ExpeditionProgress()
        guard progress.active == nil else { return false }
        progress.active = ExpeditionRun(trail: trail)
        expeditions = progress
        return true
    }

    // A stale button from the previous stop must not act on the current one.
    @discardableResult
    mutating func takeExpeditionChoice(_ choiceID: String, runID: UUID, stopIndex: Int) -> Bool {
        guard var progress = expeditions, var run = progress.active,
              run.id == runID, run.stopIndex == stopIndex,
              let stop = run.nextStop, let choice = stop.choices.first(where: { $0.id == choiceID }),
              run.canTake(choice) else { return false }
        run.supplies = min(ExpeditionRun.maxSupplies, run.supplies + choice.supplyChange)
        run.lastFind = choice.find
        if let find = choice.find { run.carried.append(find) }
        run.stopIndex += 1
        if run.nextStop == nil {
            finishExpedition(run, progress: &progress, completed: true)
        } else {
            progress.active = run
        }
        expeditions = progress
        return true
    }

    @discardableResult
    mutating func returnFromExpedition(runID: UUID) -> Bool {
        guard var progress = expeditions, let run = progress.active, run.id == runID else { return false }
        finishExpedition(run, progress: &progress, completed: false)
        expeditions = progress
        return true
    }

    @discardableResult
    mutating func displaySpecimen(_ find: ExpeditionFind?) -> Bool {
        guard var progress = expeditions, find.map({ progress.finds.contains($0) }) != false else { return false }
        progress.displayedFind = find
        expeditions = progress
        return true
    }

    private mutating func finishExpedition(
        _ run: ExpeditionRun, progress: inout ExpeditionProgress, completed: Bool
    ) {
        let newFinds = run.carried.filter { progress.finds.insert($0).inserted }
        if let newest = newFinds.last { progress.lastFind = newest }
        let earnedXP = newFinds.count * 4 + (completed ? 10 : 0)
        progress.active = nil
        progress.report = ExpeditionReport(trail: run.trail, completed: completed,
                                           newFinds: newFinds, xp: earnedXP)
        if earnedXP > 0 { reward(earnedXP) }
        if completed {
            var notebook = progress.stamps ?? [:]
            var stamps = notebook[run.trail] ?? []
            let newStamps = TrailStamp.allCases.filter { $0.earned(on: run) && stamps.insert($0).inserted }
            notebook[run.trail] = stamps
            progress.stamps = notebook
            progress.report?.newStamps = newStamps
            if !newStamps.isEmpty {
                record("Notebook: " + newStamps.map(\.title).joined(separator: ", ") + " at \(run.trail.title).")
            }
            progress.finishedTrails.insert(run.trail)
            happiness += 8
            bond += 3
            clamp()
        }
        if !newFinds.isEmpty { record("Found " + newFinds.map(\.name).joined(separator: ", ") + " at \(run.trail.title).") }
        else if completed { record("Finished the \(run.trail.title) trail.") }
    }
}

/// Save atomically and keep the previous valid state for crash/corruption recovery.
enum PetPersistence {
    static func backup(_ url: URL) -> URL { url.appendingPathExtension("backup") }
    private static func validatedPet(in data: Data) -> Pet? {
        guard let pet = try? JSONDecoder().decode(Pet.self, from: data),
              pet.level > 0, pet.level <= 1_000_000, pet.xp >= 0, pet.xp < pet.neededXP,
              pet.expeditions?.isValid != false,
              pet.mosaic?.isValid != false,
              (0...1_000_000).contains(pet.mosaicsFinished ?? 0),
              [pet.happiness, pet.fullness, pet.energy, pet.cleanliness, pet.bond]
                .allSatisfy({ $0.isFinite && (0...100).contains($0) }) else { return nil }
        return pet
    }
    static func load(from url: URL) -> (pet: Pet, recovered: Bool, unreadable: Bool) {
        let fm = FileManager.default
        for candidate in [url, backup(url)] {
            if let data = try? Data(contentsOf: candidate), let pet = validatedPet(in: data) {
                return (pet, candidate != url, false)
            }
        }
        return (Pet(), false, fm.fileExists(atPath: url.path) || fm.fileExists(atPath: backup(url).path))
    }
    static func save(_ pet: Pet, to url: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let previous = try? Data(contentsOf: url), validatedPet(in: previous) != nil {
            try previous.write(to: backup(url), options: .atomic)
        }
        try JSONEncoder().encode(pet).write(to: url, options: .atomic)
    }
    static func reset(at url: URL) throws {
        let fm = FileManager.default
        for candidate in [backup(url), url] where fm.fileExists(atPath: candidate.path) {
            try fm.removeItem(at: candidate)
        }
    }
}

#if DEBUG
/// An in-memory copy for the optional QA-only play session.
extension Pet {
    func unlockedPlayCopy(now: Date = Date()) -> Pet {
        var copy = self
        copy.level = max(25, level)
        copy.xp = 0
        copy.streak = max(7, streak)
        copy.wins = max(5, wins)
        copy.games = max(copy.games, copy.wins)
        copy.counts["Feed"] = max(10, counts["Feed", default: 0])
        copy.counts["Polish"] = max(10, counts["Polish", default: 0])
        var cabinet = ExpeditionProgress()
        cabinet.finds = Set(ExpeditionFind.allCases)
        cabinet.finishedTrails = Set(ExpeditionTrail.allCases)
        cabinet.lastFind = lastExpeditionFind ?? ExpeditionFind.allCases.first
        copy.expeditions = cabinet
        copy.sleeping = false
        copy.refillPlayMeters(now: now)
        return copy
    }

    mutating func refillPlayMeters(now: Date = Date()) {
        happiness = 100
        fullness = 100
        cleanliness = 100
        energy = 100
        bond = 100
        updated = now
    }
}
#endif
