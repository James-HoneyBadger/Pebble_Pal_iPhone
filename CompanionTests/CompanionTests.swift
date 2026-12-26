import Foundation

@main struct CompanionTests {
    @MainActor static func main() throws {
        for player in RockMove.allCases {
            assert(player.outcome(against:player) == .draw)
            let outcomes = RockMove.allCases.filter { player != $0 }.map { player.outcome(against:$0) }
            assert(outcomes.contains(.win) && outcomes.contains(.lose))
        }
        let folder=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:folder) }
        let url=folder.appendingPathComponent("pet.json")
        let store=CompanionStore(url:url)
        assert(store.care(.pet))
        assert(store.care(.feed,snack:Snack.all[0]))
        assert(store.care(.polish))
        assert(store.care(.sleep))
        assert(!store.care(.feed,snack:Snack.all[0]))
        assert(store.care(.sleep))
        store.play(.rock,opponent:.scissors)
        assert(store.pet.wins == 1)
        store.rename("  Sapphire  "); store.chooseScene("Beach"); store.chooseSkin("Crystal")
        assert(store.pet.name == "Sapphire")
        assert(store.pet.scene == "Beach" && store.pet.skin == "Granite")
        store.chooseScene("Invalid"); assert(store.pet.scene == "Beach")
        let reloaded=CompanionStore(url:url)
        assert(reloaded.pet.name == "Sapphire" && reloaded.pet.wins == 1 && reloaded.pet.scene == "Beach")
        let bad=folder.appendingPathComponent("bad.json")
        let bytes=Data("unreadable".utf8); try bytes.write(to:bad)
        let blocked=CompanionStore(url:bad)
        assert(blocked.saveFailed)
        _ = blocked.care(.pet)
        let current=try Data(contentsOf:bad)
        assert(current==bytes)
        print("Companion model: care, game choices, progression, style locks, reopen, corrupt-save preservation PASS")
    }
}
