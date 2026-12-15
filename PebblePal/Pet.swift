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
struct Pet: Codable {
    var name = "Rocky"
    var happiness = 80.0, fullness = 70.0, energy = 100.0, cleanliness = 90.0, bond = 10.0
    var xp = 0, level = 1, streak = 1, wins = 0, games = 0
    var sleeping = false
    var skin = "Granite", accessory = "None", scene = "Meadow"
    var created = Date(), updated = Date(), lastVisit = Date()
    var counts: [String: Int] = [:]
    var journal: [JournalEntry] = []
    var neededXP: Int { 30 + level * 20 }
    var age: Int { max(0, Calendar.current.dateComponents([.day], from: created, to: Date()).day ?? 0) }
    var interactions: Int { counts.values.reduce(0,+) }
    var trophies: [String] {
        var a: [String] = []
        if interactions > 0 { a.append("First hello") }
        if counts["Feed", default: 0] >= 10 { a.append("Rock chef") }
        if counts["Polish", default: 0] >= 10 { a.append("Shining star") }
        if bond >= 90 { a.append("Best friends") }
        if level >= 5 { a.append("Growing up") }
        if wins >= 5 { a.append("Game champion") }
        if streak >= 7 { a.append("One week together") }
        return a
    }
    mutating func advance(to now: Date = Date()) {
        let hours = min(8, max(0, now.timeIntervalSince(updated) / 3600))
        guard hours > 0 else { return }
        if sleeping { energy += hours * 360; fullness -= hours * 3.6 }
        else { happiness -= hours * 36; fullness -= hours * 28.8; energy -= hours * 21.6; cleanliness -= hours * 14.4; bond -= hours * 7.2 }
        clamp(); updated = now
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

/// Save atomically and keep the previous valid state for crash/corruption recovery.
enum PetPersistence {
    static func backup(_ url: URL) -> URL { url.appendingPathExtension("backup") }
    static func load(from url: URL) -> (pet: Pet, recovered: Bool, unreadable: Bool) {
        let fm = FileManager.default
        for candidate in [url, backup(url)] {
            if let data = try? Data(contentsOf: candidate),
               let pet = try? JSONDecoder().decode(Pet.self, from: data),
               pet.level > 0, pet.level <= 1_000_000, pet.xp >= 0, pet.xp < pet.neededXP,
               [pet.happiness, pet.fullness, pet.energy, pet.cleanliness, pet.bond].allSatisfy({ $0.isFinite && (0...100).contains($0) }) {
                return (pet, candidate != url, false)
            }
        }
        return (Pet(), false, fm.fileExists(atPath: url.path) || fm.fileExists(atPath: backup(url).path))
    }
    static func save(_ pet: Pet, to url: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let previous = try? Data(contentsOf: url),
           (try? JSONDecoder().decode(Pet.self, from: previous)) != nil {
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
