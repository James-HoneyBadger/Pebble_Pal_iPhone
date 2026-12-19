import Foundation

@main struct CompanionTests {
    @MainActor static func main() throws {
        // Test V2 Pet model care interactions
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:folder) }
        let url = folder.appendingPathComponent("pet.json")

        // Test initial state and care actions
        let store = CompanionStore(url: url)
        assert(store.care(.pet), "Pet interaction should succeed")
        assert(store.care(.feed, snack: Snack.all[0]), "Feed with level 1 snack should succeed")
        assert(store.care(.polish), "Polish should succeed")
        assert(store.care(.sleep), "Sleep should succeed")

        // Sleeping blocks feeding, and waking permits care again.
        let asleepInteractions = store.pet.interactions
        assert(!store.care(.feed, snack: Snack.all[0]), "Feeding a sleeping pet must be rejected")
        assert(store.pet.interactions == asleepInteractions)
        assert(store.care(.sleep), "Wake should succeed")
        assert(store.care(.feed, snack: Snack.all[0]), "Feeding an awake pet should succeed")
        assert(store.care(.talk), "Talking to your companion should succeed")

        // Test rename functionality
        store.rename("  Sapphire  ")
        assert(store.pet.name == "Sapphire", "Rename should trim whitespace and cap at 30 chars")

        // Test scene selection with level requirements
        store.chooseScene("Beach")
        assert(store.pet.scene == "Beach", "Scene selection should work for unlocked scenes")
        assert(store.pet.skin == "Granite", "Skin should remain Granite initially")

        // Test skin selection with level requirements
        store.chooseSkin("Crystal")
        assert(store.pet.skin == "Granite", "Locked skin must remain unavailable")
        var unlocked = store.pet
        unlocked.level = 12
        unlocked.xp = 0
        try PetPersistence.save(unlocked, to: url)
        let experienced = CompanionStore(url: url)
        experienced.chooseSkin("Crystal")
        assert(experienced.pet.skin == "Crystal", "Unlocked skin should be selectable")

        // Test invalid scene rejection
        experienced.chooseScene("Invalid")
        assert(experienced.pet.scene == "Beach", "Invalid scene should be rejected, keeping previous valid selection")

        // Test persistence across reloads
        let reloaded = CompanionStore(url: url)
        assert(reloaded.pet.name == "Sapphire", "Reloaded pet name should persist")
        assert(reloaded.pet.wins == 0 && reloaded.pet.games == 0, "Historical game counters preserved but not incremented without games")
        assert(reloaded.pet.scene == "Beach", "Reloaded scene should persist")

        // Test corrupt save recovery
        let bad = folder.appendingPathComponent("bad.json")
        let bytes = Data("unreadable".utf8)
        try bytes.write(to: bad)
        let blocked = CompanionStore(url: bad)
        assert(blocked.saveFailed, "Corrupt save should set saveFailed flag")
        _ = blocked.care(.pet) // Should not crash
        let current = try Data(contentsOf: bad)
        assert(current == bytes, "Corrupt file should remain unchanged")

        print("Companion model: care, rename, scene/skin selection, persist, corrupt-save recovery PASS")
    }
}
