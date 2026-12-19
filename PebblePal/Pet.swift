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
    var narrative: String? = nil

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

enum PalDifficulty: String, CaseIterable, Codable, Identifiable {
    case relaxed, balanced, adventurous, expert
    var id: Self { self }
    var title: String { rawValue.capitalized }
    var supplies: Int {
        switch self { case .relaxed: 7; case .balanced: 6; case .adventurous: 5; case .expert: 4 }
    }
    var careRate: Double {
        switch self { case .relaxed: 0.65; case .balanced: 1; case .adventurous: 1.25; case .expert: 1.55 }
    }
    var detail: String {
        switch self {
        case .relaxed: "Extra supplies and slower care changes."
        case .balanced: "The original supply and care balance."
        case .adventurous: "A smaller pack and more frequent care."
        case .expert: "Plan detours carefully and pay closer attention to your pal."
        }
    }
}

struct OutfitPreset: Codable, Identifiable, Equatable {
    var id = UUID()
    let name: String
    let skin: String
    let accessory: String
    let scene: String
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
    var difficulty: PalDifficulty? = nil
    var effectiveDifficulty: PalDifficulty { difficulty ?? .balanced }
    @discardableResult mutating func setDifficulty(_ value: PalDifficulty) -> Bool {
        guard !sleeping, expeditions?.active == nil else { return false }
        difficulty = value
        return true
    }
    var lastNarratives: [String: String]? = nil
    // Additive, persisted per-action reward cooldown; absent in historical saves.
    var lastCareRewards: [String: Date]? = nil
    static let careRewardInterval: TimeInterval = 30
    var outfits: [OutfitPreset]? = nil
    @discardableResult mutating func saveOutfit(named name: String) -> Bool {
        let clean = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(30))
        var saved = outfits ?? []
        guard !sleeping, !clean.isEmpty, saved.count < 12 else { return false }
        saved.append(OutfitPreset(name: clean, skin: skin, accessory: accessory, scene: scene))
        outfits = saved
        return true
    }
    @discardableResult mutating func applyOutfit(_ id: UUID) -> Bool {
        guard !sleeping, let outfit = outfits?.first(where: { $0.id == id }) else { return false }
        // A saved look only contains styles this pet previously selected.
        skin = outfit.skin; accessory = outfit.accessory; scene = outfit.scene
        return true
    }
    @discardableResult mutating func deleteOutfit(_ id: UUID) -> Bool {
        guard !sleeping, var saved = outfits, saved.contains(where: { $0.id == id }) else { return false }
        saved.removeAll { $0.id == id }; outfits = saved
        return true
    }

    var lastExpeditionFind: ExpeditionFind? { expeditions?.lastFind }
    var habitatFind: ExpeditionFind? { expeditions?.displayedFind ?? lastExpeditionFind }
    var neededXP: Int { 30 + level * 20 }
    var age: Int { max(0, Calendar.current.dateComponents([.day], from: created, to: Date()).day ?? 0) }
    var interactions: Int {
        counts.values.reduce(0) { total, value in
            let (next, overflow) = total.addingReportingOverflow(max(0, value))
            return overflow ? Int.max : next
        }
    }
    // Optional stable identifiers: existing V1 and earlier V2 saves decode unchanged.
    var earnedTrophies: Set<String>? = nil

    static let trophyCatalog: [(id: String, title: String, detail: String)] = [
        ("hello", "First hello", "Share your first care interaction."),
        ("chef", "Rock chef", "Offer ten snacks."),
        ("polish", "Shining star", "Polish your pal ten times."),
        ("conversation", "Quiet conversations", "Talk with your pal ten times."),
        ("tunes", "Music together", "Share ten tunes."),
        ("walks", "Walking buddies", "Take ten walks together."),
        ("trusted", "Trusted friend", "Reach a bond of 50."),
        ("best", "Best friends", "Reach a bond of 90."),
        ("growth", "Growing up", "Reach level 5."),
        ("seasoned", "Seasoned companion", "Reach level 10."),
        ("veteran", "A life together", "Reach level 20."),
        ("week", "One week together", "Reach a seven-day visit streak."),
        ("month", "Month of memories", "Spend 30 days together."),
        ("year", "A year of friendship", "Spend 365 days together."),
        ("hundred", "Little moments", "Share 100 care interactions."),
        ("fiveHundred", "Faithful companions", "Share 500 care interactions."),
        ("firstFind", "First field find", "Bring home your first specimen."),
        ("firstTrail", "First trail complete", "Complete any outing."),
        ("halfCabinet", "Curious collector", "Collect six different specimens."),
        ("trailFriend", "Trail friend", "Complete all three trails."),
        ("fullCabinet", "Full field cabinet", "Collect all twelve specimens."),
        ("threeStamps", "Field notes", "Earn three different trail stamps."),
        ("sixStamps", "Explorer's notebook", "Earn six different trail stamps."),
        ("allStamps", "Field notebook complete", "Earn all nine trail stamps."),
        ("legacy", "Classic companion", "A special achievement carried forward from the original edition.")
    ]
    func eligibleTrophies(at now: Date = Date()) -> Set<String> {
        var result = Set<String>()
        func award(_ id: String, _ condition: Bool) { if condition { result.insert(id) } }
        let days = max(0, Calendar.current.dateComponents([.day], from: created, to: now).day ?? 0)
        let finds = expeditions?.finds.count ?? 0
        let trails = expeditions?.finishedTrails.count ?? 0
        let stamps = ExpeditionTrail.allCases.reduce(0) { $0 + (expeditions?.stamps(for: $1).count ?? 0) }
        award("hello", interactions > 0)
        award("chef", counts["Feed", default: 0] >= 10)
        award("polish", counts["Polish", default: 0] >= 10)
        award("conversation", counts["Talk", default: 0] >= 10)
        award("tunes", counts["Music", default: 0] >= 10)
        award("walks", counts["Walk", default: 0] >= 10)
        award("trusted", bond >= 50); award("best", bond >= 90)
        award("growth", level >= 5); award("seasoned", level >= 10); award("veteran", level >= 20)
        award("week", streak >= 7); award("month", days >= 30); award("year", days >= 365)
        award("hundred", interactions >= 100); award("fiveHundred", interactions >= 500)
        award("firstFind", finds >= 1); award("firstTrail", trails >= 1)
        award("halfCabinet", finds >= 6); award("trailFriend", trails == ExpeditionTrail.allCases.count)
        award("fullCabinet", finds == ExpeditionFind.allCases.count)
        award("threeStamps", stamps >= 3); award("sixStamps", stamps >= 6); award("allStamps", stamps == 9)
        award("legacy", wins >= 5)
        return result
    }
    var trophyIDs: Set<String> { (earnedTrophies ?? []).union(eligibleTrophies()) }
    var trophies: [String] { let ids = trophyIDs; return Self.trophyCatalog.filter { ids.contains($0.id) }.map(\.title) }
    mutating func rememberTrophies(at now: Date = Date()) {
        let earned = (earnedTrophies ?? []).union(eligibleTrophies(at: now))
        if !earned.isEmpty { earnedTrophies = earned }
    }
    mutating func advance(to now: Date = Date()) {
        // A visit is a welcome, not a deadline. Absence is bounded, never
        // lowers bond, and cannot take a healthy pal below its care floors.
        let hours = min(6, max(0, now.timeIntervalSince(updated) / 3600))
        let rateMultiplier = effectiveDifficulty.careRate
        guard hours > 0 else { return }
        func reduced(_ value: Double, at rate: Double, floor: Double) -> Double {
            min(value, max(floor, value - hours * rate * rateMultiplier))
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
        rememberTrophies(at: now)
        advance(to: now)
        let c = Calendar.current
        let days = c.dateComponents([.day], from: c.startOfDay(for: lastVisit), to: c.startOfDay(for: now)).day ?? 0
        if days > 0 { streak = days == 1 ? (streak == Int.max ? Int.max : streak + 1) : 1; lastVisit = now }
        rememberTrophies(at: now)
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
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: lastVisit),
                                           to: calendar.startOfDay(for: now)).day ?? 0
        if days > 0 && interactions > 0 {
            // Welcome a returning friend without guilt, deadlines or rewards.
            switch scene {
            case "Beach": return "A little sea air and a familiar friend. Perfect."
            case "Space": return "Even among the stars, I'm glad you're here."
            default: return "A lovely day to sit together for a while."
            }
        }
        if bond >= 60 { return "There you are, my favorite traveling companion." }
        if days == 0 && interactions > 0 {
            return "A little more time together sounds lovely."
        }
        return "Hello, friend!"
    }

    private mutating func palLine(_ action: Care, snack: Snack? = nil) -> String {
        var lines: [String]
        switch action {
        case .feed:
            lines = ["Yum! \(snack?.id ?? "A snack")!", "A little crunch goes a long way.", "A very fine snack indeed.",
                     "That was exactly what I fancied.", "The best meals are shared.", "A happy pebble has a full little tummy.",
                     "Saving the last crumb for later. Maybe.", "You always know what to bring."]
        case .pet:
            lines = ["You're my favorite human.", "A little pat, a big smile.", "That's the spot!", "I feel a little warmer now.",
                     "A small moment can mean a great deal.", "Sometimes quiet company is the nicest company.",
                     "If a pebble could hug, I'd hug you back.", "Here's a little rock-sized smile."]
            if bond >= 60 { lines += ["My favorite human.", "Best part of my day.", "You make this little rock feel big.",
                                      "We've made quite a collection of memories.", "Home is wherever we sit together."] }
        case .polish:
            lines = ["Look at me sparkle!", "Shiny enough to catch the sun.", "A pebble can have a good hair day too.",
                     "Even the little flecks are shining.", "I feel fresh as a river stone.", "Now I can see the light dancing.",
                     "A little care makes a world of difference.", "Who needs a mirror when you're a pebble?"]
        case .sleep:
            lines = sleeping ? ["Sweet dreams…", "Off to the land of soft moss.", "Goodnight, my friend.",
                                 "I'll dream of our next adventure.", "The world can wait a little.", "See you on the sunny side of sleep."] :
                ["Good morning!", "What a lovely rest.", "Ready to rock again.", "I had a dream about a very large moon.",
                 "Let's make today a little adventure.", "Rested, refreshed, and still very much a rock."]
        case .talk:
            lines = ["Rock on!", "I'm listening.", "Life is pretty solid.", "What's the smallest good thing about today?",
                     "Have you ever watched the shadows move across a stone?", "We don't have to do anything special to have a nice day.",
                     "I wonder what the next bend in the path will bring.", "Every little moment counts."]
            if let find = habitatFind {
                lines += ["Remember finding \(find.name.lowercased())? I do.", "Let's make another little memory.",
                          "Our \(find.name.lowercased()) has quite a story."]
            }
            if let trip = expeditions?.active, let stop = trip.nextStop {
                lines += ["I wonder what we'll find at \(stop.name.lowercased()).", "I'm glad you're exploring \(trip.trail.title) with me."]
            } else if scene == "Beach" { lines += ["The waves have stories too.", "Each tide leaves a different surprise."] }
            else if scene == "Space" { lines += ["Even the stars look like tiny pebbles.", "Do you think the moon misses its rocks?"] }
            else { lines += ["I like the quiet sound of a meadow.", "The little flowers look especially brave today."] }
        case .walk:
            lines = ["That was a lovely walk!", "The little things are the best things.", "A new view with my favorite friend.",
                     "The world is bigger than a pebble.", "I think I spotted a new shade of green.",
                     "A little farther, a little closer.", "Let's remember that little path."]
        case .music:
            lines = ["Rock and roll!", "That melody feels like home.", "A tune for two.", "Music makes the quiet feel alive.",
                     "If I had feet, I'd be dancing.", "That little phrase is my favorite.", "Let's listen together awhile."]
        }
        if action != .sleep, let trip = expeditions?.active {
            lines.append("A little moment together on \(trip.trail.title).")
        }
        let previous = lastNarratives?[action.rawValue]
        let choices = lines.filter { $0 != previous }
        let result = choices.randomElement() ?? lines[0]
        var history = lastNarratives ?? [:]
        history[action.rawValue] = result
        lastNarratives = history
        return result
    }

    func canCare(_ action: Care, snack: Snack? = nil) -> Bool {
        if sleeping { return action == .sleep }
        if action == .walk && energy < 15 { return false }
        if action == .music && energy < 5 { return false }
        if action == .feed { return snack.map { level >= $0.level } ?? false }
        return true
    }

    mutating func care(_ action: Care, snack: Snack? = nil, at now: Date = Date()) -> String {
        advance(to: now)
        if sleeping && action != .sleep { return "Zzz… wake me later." }
        if action == .walk && energy < 15 { return "Too tired for a walk. Nap time?" }
        if action == .music && energy < 5 { return "A little rest first?" }
        if action == .feed && !canCare(action, snack: snack) { return "That snack is not unlocked yet." }
        let rewardReady = lastCareRewards?[action.rawValue].map { now.timeIntervalSince($0) >= Self.careRewardInterval } ?? true
        // Immediate care remains responsive. Only progression rewards are paced.
        var xpReward = 0
        var bondReward = 0.0
        switch action {
        case .feed:
            guard let snack else { return "That snack is not unlocked yet." }
            fullness += Double(snack.fullness); happiness += Double(snack.happiness); energy += Double(snack.energy); cleanliness -= 3
            bondReward = 2; xpReward = 5 + snack.happiness / 5
        case .pet: happiness += 10; bondReward = 5; xpReward = 4
        case .polish: cleanliness += 25; happiness += 8; bondReward = 3; xpReward = 4
        case .sleep: sleeping.toggle(); if sleeping { xpReward = 3 }
        case .talk: happiness += 5; bondReward = 4; xpReward = 3
        case .walk: energy -= 12; happiness += 10; fullness -= 5; bondReward = 4; xpReward = 6
        case .music: happiness += 12; energy -= 5; bondReward = 3; xpReward = 4
        }
        let message = palLine(action, snack: snack)
        if rewardReady {
            var rewards = lastCareRewards ?? [:]
            rewards[action.rawValue] = now
            lastCareRewards = rewards
            bond += bondReward; reward(xpReward)
            if counts[action.rawValue, default: 0] < Int.max { counts[action.rawValue, default: 0] += 1 }
            record(message)
        }
        clamp(); rememberTrophies(at: now)
        return message
    }
}


extension Pet {
    @discardableResult
    mutating func startExpedition(_ trail: ExpeditionTrail) -> Bool {
        var progress = expeditions ?? ExpeditionProgress()
        guard !sleeping, progress.active == nil else { return false }
        var run = ExpeditionRun(trail: trail)
        run.supplies = effectiveDifficulty.supplies
        run.narrative = ["A new little adventure awaits on \(trail.title).", "Let's see what the path has in store.",
                         "I'm glad we're exploring together.", "Perhaps there's a treasure around the bend."].randomElement()
        progress.active = run
        expeditions = progress
        rememberTrophies()
        return true
    }

    // A stale button from the previous stop must not act on the current one.
    @discardableResult
    mutating func takeExpeditionChoice(_ choiceID: String, runID: UUID, stopIndex: Int) -> Bool {
        guard !sleeping, var progress = expeditions, var run = progress.active,
              run.id == runID, run.stopIndex == stopIndex,
              let stop = run.nextStop, let choice = stop.choices.first(where: { $0.id == choiceID }),
              run.canTake(choice) else { return false }
        run.supplies = min(ExpeditionRun.maxSupplies, run.supplies + choice.supplyChange)
        run.lastFind = choice.find
        if let find = choice.find { run.carried.append(find) }
        if choice.supplyChange < 0 {
            energy -= Double(-choice.supplyChange) * 1.5
            fullness -= 1
        } else if choice.supplyChange > 0 {
            energy += Double(choice.supplyChange) * 3
            fullness += Double(choice.supplyChange)
        } else { energy -= 0.5 }
        happiness += 1
        clamp()
        run.stopIndex += 1
        if let find = choice.find {
            run.narrative = ["Look, \(find.name.lowercased())! A tiny treasure.", "I'll remember finding \(find.name.lowercased()) here.",
                             "What a surprise! Let's keep it safe.", "Some things are worth the little detour."].randomElement()
        } else if choice.supplyChange > 0 {
            run.narrative = ["A little rest makes the whole walk sweeter.", "That's better. A fresh start for our next stop.",
                             "I'm glad we took our time."].randomElement()
        } else {
            run.narrative = ["On we go, together.", "The path has so much to show us.", "A quiet little stretch of trail."].randomElement()
        }
        if run.nextStop == nil {
            finishExpedition(run, progress: &progress, completed: true)
        } else {
            progress.active = run
        }
        expeditions = progress
        rememberTrophies()
        return true
    }

    @discardableResult
    mutating func returnFromExpedition(runID: UUID) -> Bool {
        guard !sleeping, var progress = expeditions, let run = progress.active, run.id == runID else { return false }
        finishExpedition(run, progress: &progress, completed: false)
        expeditions = progress
        rememberTrophies()
        return true
    }

    @discardableResult
    mutating func displaySpecimen(_ find: ExpeditionFind?) -> Bool {
        guard !sleeping, var progress = expeditions, find.map({ progress.finds.contains($0) }) != false else { return false }
        progress.displayedFind = find
        expeditions = progress
        rememberTrophies()
        return true
    }

    private mutating func finishExpedition(
        _ run: ExpeditionRun, progress: inout ExpeditionProgress, completed: Bool
    ) {
        let newFinds = run.carried.filter { progress.finds.insert($0).inserted }
        if let newest = newFinds.last { progress.lastFind = newest }
        let earnedXP = newFinds.count * 4 + (completed && !progress.finishedTrails.contains(run.trail) ? 10 : 0)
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
            let firstCompletion = progress.finishedTrails.insert(run.trail).inserted
            happiness += 8
            if firstCompletion || !newFinds.isEmpty || !newStamps.isEmpty { bond += 3 }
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
              !pet.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              pet.streak >= 1, pet.wins >= 0, pet.games >= pet.wins,
              pet.counts.values.allSatisfy({ $0 >= 0 }),
              pet.lastCareRewards.map({ $0.count <= Care.allCases.count && $0.keys.allSatisfy { key in Care.allCases.contains { $0.rawValue == key } } && $0.values.allSatisfy { $0.timeIntervalSinceReferenceDate.isFinite } }) != false,
              pet.outfits.map({ $0.count <= 12 && Set($0.map(\.id)).count == $0.count && $0.allSatisfy { !$0.name.isEmpty && $0.name.count <= 30 } }) != false,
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
        let data = try JSONEncoder().encode(pet)
        guard validatedPet(in: data) != nil else { throw CocoaError(.coderInvalidValue) }
        let fm = FileManager.default
        try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let previous = try? Data(contentsOf: url), validatedPet(in: previous) != nil {
            try previous.write(to: backup(url), options: .atomic)
        }
        try data.write(to: url, options: .atomic)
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
