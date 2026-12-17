import SwiftUI
import Foundation

// A native platform's pet is stored locally in its own sandbox. No network or account.
@MainActor final class CompanionStore: ObservableObject {
    @Published private(set) var pet: Pet
    @Published private(set) var message = "Hello, friend!"
    @Published private(set) var saveFailed = false
    @Published private(set) var recovered = false
    private var unreadable = false
    private let url: URL
    init(url: URL? = nil) {
        self.url = url ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("PebblePal/pet.json")
        let result = PetPersistence.load(from: self.url)
        pet = result.pet
        unreadable = result.unreadable
        recovered = result.recovered
        saveFailed = result.unreadable
        visit()
    }
    func save() {
        guard !unreadable else { return }
        do { try PetPersistence.save(pet, to: url); saveFailed = false }
        catch { saveFailed = true }
    }
    func visit() { pet.visit(); save() }
    func tick() { pet.advance(); save() }
    @discardableResult func care(_ action: Care, snack: Snack? = nil) -> Bool {
        let before = pet.interactions
        message = pet.care(action, snack: snack)
        save()
        return pet.interactions > before
    }
    func play(_ move: RockMove, opponent: RockMove = RockMove.allCases.randomElement()!) {
        let outcome = move.outcome(against: opponent)
        if pet.play(win: outcome == .win) {
            message = "\(opponent.rawValue)! \(outcome.rawValue)"
        } else { message = "A little rest first?" }
        save()
    }
    func chooseSkin(_ value: String) {
        guard let option = CompanionStyle.skins.first(where: {$0.name == value}), pet.level >= option.level else { return }
        pet.skin = value; save()
    }
    func chooseScene(_ value: String) {
        guard CompanionStyle.scenes.contains(value) else { return }
        pet.scene = value; save()
    }
    func rename(_ value: String) {
        let name = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if !name.isEmpty { pet.name = String(name.prefix(30)); save() }
    }
    var mood: String {
        if pet.sleeping { return "Dreaming" }
        if pet.energy < 20 { return "Sleepy" }
        if pet.fullness < 25 { return "Hungry" }
        if pet.happiness < 30 { return "Needs a hug" }
        return pet.happiness >= 75 ? "Happy" : "Content"
    }
}
enum RockMove: String, CaseIterable, Identifiable {
    case rock = "Rock", paper = "Paper", scissors = "Scissors"
    enum Outcome: String { case win = "You win!", draw = "A tie!", lose = "Good try!" }
    var id: String { rawValue }
    var symbol: String {
        switch self { case .rock: "circle.fill"; case .paper: "hand.raised.fill"; case .scissors: "scissors" }
    }
    func outcome(against other: Self) -> Outcome {
        if self == other { return .draw }
        return [(Self.rock,Self.scissors),(.paper,.rock),(.scissors,.paper)].contains { $0.0 == self && $0.1 == other } ? .win : .lose
    }
}
enum CompanionStyle {
    static let skins: [(name: String, level: Int)] = [("Granite",1),("Marble",2),("Obsidian",3),("Jade",4),("Rose Quartz",5),("Gold",8),("Crystal",12)]
    static let scenes = ["Meadow","Beach","Space"]
    static func tint(_ skin: String) -> Color {
        switch skin {
        case "Marble": Color(red:0.86,green:0.82,blue:0.76)
        case "Obsidian": Color(red:0.27,green:0.29,blue:0.34)
        case "Jade": .green
        case "Rose Quartz": .pink
        case "Gold": .yellow
        case "Crystal": .cyan
        default: Color(red:0.66,green:0.70,blue:0.73)
        }
    }
}
