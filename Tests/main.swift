import Foundation
var p = Pet()
let t = p.updated
p.advance(to:t.addingTimeInterval(3600))
assert(abs(p.happiness - 76) < 0.001)
assert(abs(p.fullness - 65.2) < 0.001)
p = Pet()
_ = p.care(.feed,snack:Snack.all[0])
assert(p.fullness > 84 && p.counts["Feed"] == 1)
let before = p.xp
_ = p.care(.feed,snack:Snack.all.last!)
assert(p.xp == before)
_ = p.care(.sleep)
assert(p.sleeping)
let n = p.interactions
_ = p.care(.walk)
assert(p.interactions == n)
p.energy = 0
p.advance(to:p.updated.addingTimeInterval(3600))
assert(p.energy == 100)
_ = p.care(.sleep)
assert(!p.sleeping)
p.reward(500)
assert(p.level > 1 && p.xp < p.neededXP)
let data = try JSONEncoder().encode(p)
let decoded = try JSONDecoder().decode(Pet.self,from:data)
assert(decoded.level == p.level && decoded.wins == p.wins)
assert(decoded.journal.count == p.journal.count)
p.lastVisit = Calendar.current.date(byAdding:.day,value:-1,to:Date())!
let streak = p.streak
p.visit()
assert(p.streak == streak+1)
p.visit()
assert(p.streak == streak+1)
// Three days away are no harsher than the bounded idle window.
var away = Pet()
let originalAway = away
let awayAt = away.updated
var sixHours = away
sixHours.advance(to: awayAt.addingTimeInterval(6 * 3600))
away.advance(to: awayAt.addingTimeInterval(72 * 3600))
assert(away.happiness == sixHours.happiness && away.fullness == sixHours.fullness)
assert(away.energy == sixHours.energy && away.cleanliness == sixHours.cleanliness)
assert(away.bond == originalAway.bond && away.level == originalAway.level && away.xp == originalAway.xp)
assert(away.happiness >= 40 && away.fullness >= 35 && away.energy >= 30 && away.cleanliness >= 45)
assert(away.updated == awayAt.addingTimeInterval(72 * 3600))
let afterAbsence = away
away.advance(to: awayAt)
assert(away.happiness == afterAbsence.happiness && away.updated == afterAbsence.updated)
away.energy = 12
away.advance(to: away.updated.addingTimeInterval(3600))
assert(away.energy == 12) // A floor does not grant free energy to an already tired pal.
print("All model smoke tests passed.")
let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
let saveURL = folder.appendingPathComponent("pet.json")
defer { try? FileManager.default.removeItem(at: folder) }
var saved = Pet()
saved.name = "Pebbles"
try PetPersistence.save(saved, to: saveURL)
saved.name = "Boulder"
try PetPersistence.save(saved, to: saveURL)
assert(PetPersistence.load(from: saveURL).pet.name == "Boulder")
try Data("invalid".utf8).write(to: saveURL)
let recovered = PetPersistence.load(from: saveURL)
assert(recovered.recovered && recovered.pet.name == "Pebbles")
try PetPersistence.save(recovered.pet, to: saveURL)
assert(!PetPersistence.load(from: saveURL).recovered)
try PetPersistence.reset(at: saveURL)
assert(!FileManager.default.fileExists(atPath: saveURL.path))
assert(!FileManager.default.fileExists(atPath: PetPersistence.backup(saveURL).path))
print("Save recovery and reset tests passed.")


// Literal pre-v2 payload: local dates were encoded as seconds from the Apple reference date.
let legacy = Data("""
{
  "name": "Old Rocky", "happiness": 84, "fullness": 76, "energy": 66,
  "cleanliness": 95, "bond": 62, "xp": 11, "level": 7, "streak": 4,
  "wins": 5, "games": 13, "sleeping": false, "skin": "Rose Quartz",
  "accessory": "Top Hat", "scene": "Beach", "created": 814000000, "updated": 815000000,
  "lastVisit": 815000000, "counts": {"Feed": 23, "Walk": 9},
  "journal": [{"id":"8B4B3EAE-C721-4E80-8AC0-B772237887B2","date":815000000,"text":"Won a game!"}]
}
""".utf8)
var migrated = try JSONDecoder().decode(Pet.self, from: legacy)
assert(migrated.expeditions == nil && migrated.name == "Old Rocky")
assert(migrated.level == 7 && migrated.xp == 11 && migrated.bond == 62)
assert(migrated.counts["Feed"] == 23 && migrated.journal.first?.text == "Won a game!")
assert(migrated.skin == "Rose Quartz" && migrated.scene == "Beach" && migrated.wins == 5)
// Permanent upgrade regression: the complete historical save must survive a disk round trip.
assert(migrated.accessory == "Top Hat" && migrated.streak == 4 && migrated.games == 13)
assert(migrated.happiness == 84 && migrated.fullness == 76 && migrated.energy == 66)
assert(migrated.cleanliness == 95 && !migrated.sleeping)
assert(migrated.created.timeIntervalSinceReferenceDate == 814000000)
assert(migrated.updated.timeIntervalSinceReferenceDate == 815000000)
assert(migrated.lastVisit.timeIntervalSinceReferenceDate == 815000000)
assert(migrated.journal.first?.id == UUID(uuidString: "8B4B3EAE-C721-4E80-8AC0-B772237887B2"))
try legacy.write(to: saveURL, options: .atomic)
let legacyOnDisk = PetPersistence.load(from: saveURL)
assert(!legacyOnDisk.unreadable && !legacyOnDisk.recovered)
try PetPersistence.save(legacyOnDisk.pet, to: saveURL)
let legacyReloaded = PetPersistence.load(from: saveURL)
let canonical = JSONEncoder()
canonical.outputFormatting = .sortedKeys
assert(try! canonical.encode(legacyReloaded.pet) == canonical.encode(migrated))
assert(!legacyReloaded.unreadable && !legacyReloaded.recovered)

// Sleeping blocks all gameplay; after waking, low energy does not block a relaxed outing.
migrated.sleeping = true
migrated.energy = 0
assert(!migrated.startExpedition(.creek))
migrated.sleeping = false
assert(migrated.startExpedition(.creek))
let initialRun = migrated.expeditions!.active!
assert(initialRun.supplies == 6 && initialRun.stopIndex == 0)
assert(!migrated.startExpedition(.bluff))
assert(!migrated.takeExpeditionChoice("mistake", runID: initialRun.id, stopIndex: 0))
assert(!migrated.takeExpeditionChoice("bridge", runID: UUID(), stopIndex: 0))
assert(migrated.takeExpeditionChoice("bridge", runID: initialRun.id, stopIndex: 0))
assert(!migrated.takeExpeditionChoice("bridge", runID: initialRun.id, stopIndex: 0))
assert(migrated.expeditions!.active!.supplies == 4)
assert(migrated.expeditions!.active!.carried == [.riverGlass])
assert(migrated.expeditions!.finds.isEmpty)

// Quit and reopen in the middle of an expedition without losing the route or finds.
try PetPersistence.save(migrated, to: saveURL)
migrated = PetPersistence.load(from: saveURL).pet
assert(migrated.expeditions!.active!.id == initialRun.id)
assert(migrated.expeditions!.active!.stopIndex == 1)
assert(migrated.expeditions!.active!.carried == [.riverGlass])
assert(migrated.takeExpeditionChoice("reeds", runID: initialRun.id, stopIndex: 1))
assert(!migrated.takeExpeditionChoice("slate", runID: initialRun.id, stopIndex: 2))
assert(migrated.expeditions!.active!.supplies == 2)
assert(migrated.takeExpeditionChoice("rest", runID: initialRun.id, stopIndex: 2))
assert(migrated.takeExpeditionChoice("bend", runID: initialRun.id, stopIndex: 3))
assert(migrated.expeditions!.active == nil)
assert(migrated.expeditions!.finds == [.riverGlass, .willowSeed, .moonStone])
assert(migrated.lastExpeditionFind == .moonStone)
assert(migrated.expeditions!.finishedTrails == [.creek])
assert(migrated.expeditions!.report!.completed && migrated.expeditions!.report!.xp == 22)
assert(!migrated.returnFromExpedition(runID: initialRun.id))
assert(migrated.xp == 33 && migrated.games == 13 && migrated.wins == 5)

assert(migrated.startExpedition(.creek))
let revisitID = migrated.expeditions!.active!.id
assert(migrated.takeExpeditionChoice("bridge", runID: revisitID, stopIndex: 0))
assert(migrated.returnFromExpedition(runID: revisitID))
assert(migrated.expeditions!.report!.newFinds.isEmpty && migrated.expeditions!.report!.xp == 0)
assert(migrated.lastExpeditionFind == .moonStone)
assert(migrated.xp == 33)
assert(migrated.startExpedition(.bluff))
let bluffID = migrated.expeditions!.active!.id
assert(migrated.takeExpeditionChoice("mica", runID: bluffID, stopIndex: 0))
assert(migrated.returnFromExpedition(runID: bluffID))
assert(migrated.expeditions!.report!.newFinds == [.sunFlake])
assert(!migrated.expeditions!.report!.completed && migrated.expeditions!.report!.xp == 4)
assert(!migrated.expeditions!.finishedTrails.contains(.bluff))
assert(migrated.trophies.contains("First field find"))
try PetPersistence.save(migrated, to: saveURL)
assert(PetPersistence.load(from: saveURL).pet.expeditions!.finds == migrated.expeditions!.finds)
assert(PetPersistence.load(from: saveURL).pet.lastExpeditionFind == .sunFlake)

func visitPaths(_ trail: ExpeditionTrail, stopIndex: Int, supplies: Int, found: inout Set<ExpeditionFind>) {
    guard stopIndex < trail.stops.count else { return }
    let choices = trail.stops[stopIndex].choices.filter { supplies + $0.supplyChange >= 0 }
    assert(!choices.isEmpty, "No legal path at \(trail.rawValue) stop \(stopIndex)")
    for choice in choices {
        if let find = choice.find { found.insert(find) }
        visitPaths(trail, stopIndex: stopIndex + 1,
                   supplies: min(ExpeditionRun.maxSupplies, supplies + choice.supplyChange), found: &found)
    }
}
var reachable: Set<ExpeditionFind> = []
for trail in ExpeditionTrail.allCases {
    assert(Set(trail.stops.flatMap(\.choices).map(\.id)).count == trail.stops.count * 2)
    visitPaths(trail, stopIndex: 0, supplies: ExpeditionRun.startingSupplies, found: &reachable)
}
assert(reachable == Set(ExpeditionFind.allCases))

// A bad route payload recovers from the good backup. Saving the recovery must
// not promote the invalid primary into the backup slot.
try PetPersistence.save(migrated, to: saveURL)
var badRoute = migrated
assert(badRoute.startExpedition(.cove))
badRoute.expeditions!.active!.stopIndex = -1
try JSONEncoder().encode(badRoute).write(to: saveURL)
let recoveredExpedition = PetPersistence.load(from: saveURL)
assert(recoveredExpedition.recovered && recoveredExpedition.pet.expeditions!.finds == migrated.expeditions!.finds)
try PetPersistence.save(recoveredExpedition.pet, to: saveURL)
try Data("bad again".utf8).write(to: saveURL)
assert(PetPersistence.load(from: saveURL).recovered)
print("Expedition choices, collection, legacy migration, and recovery tests passed.")


let audioLoop = ToneBank.fieldNotesLoop()
let audioCue = ToneBank.sound([(0, 72, 0.32, 0.5)])
func validatePCM(_ data: Data) {
    assert(data.count > 44 && data.count.isMultiple(of: 2))
    assert(String(decoding: data.prefix(4), as: UTF8.self) == "RIFF")
    assert(String(decoding: data[8..<12], as: UTF8.self) == "WAVE")
    assert(String(decoding: data[36..<40], as: UTF8.self) == "data")
    let samples = stride(from: 44, to: data.count, by: 2).map {
        Int(Int16(bitPattern: UInt16(data[$0]) | UInt16(data[$0 + 1]) << 8))
    }
    assert(samples.first == 0 && samples.last == 0)
    guard let peak = samples.map({ abs($0) }).max() else { preconditionFailure("missing audio samples") }
    assert((500..<Int(Int16.max)).contains(peak), "audio must be audible but not clip")
}
validatePCM(audioCue)
validatePCM(audioLoop)
let originalEffects = ToneBank.Effect.allCases.map { ToneBank.effect($0) }
assert(Set(originalEffects).count == ToneBank.Effect.allCases.count)
originalEffects.forEach(validatePCM)
let careTuneSeconds = Double(ToneBank.effect(.music).count - 44) / Double(2 * ToneBank.rate)
assert((5.3...5.4).contains(careTuneSeconds))
assert(audioLoop.count > ToneBank.rate * 2 * 14 && audioLoop.count < ToneBank.rate * 2 * 15)
assert(ToneBank.fieldNotesLoop() == audioLoop)
let habitatScores = ToneBank.Habitat.allCases.map { ToneBank.habitatLoop($0) }
assert(Set(habitatScores).count == ToneBank.Habitat.allCases.count)
habitatScores.forEach(validatePCM)
for score in habitatScores {
    let seconds = Double(score.count - 44) / Double(2 * ToneBank.rate)
    assert((29...38).contains(seconds), "habitat score duration")
}
for cue in [ToneBank.Effect.pet, .feed, .walk, .polish, .keepsake, .dress, .scene, .trail, .music] {
    let variations = (0...2).map { ToneBank.effect(cue, variant: $0) }
    assert(Set(variations).count == 3, "Each foley variation should be different")
    variations.forEach(validatePCM)
}
print("Original action variants and all three soundtracks passed deterministic PCM checks.")

#if DEBUG
var real = Pet()
real.name = "One and only"
real.level = 2
real.energy = 41
let untouched = try JSONEncoder().encode(real)
var freePlay = real.unlockedPlayCopy(now: t)
assert(freePlay.name == real.name && freePlay.level >= 25 && freePlay.energy == 100)
assert(freePlay.expeditions?.finds == Set(ExpeditionFind.allCases))
freePlay.name = "Only for the visit"
let restored = try JSONDecoder().decode(Pet.self, from: untouched)
assert(restored.name == real.name)
assert(real.level == 2 && real.energy == 41 && real.expeditions == nil)
print("QA-only session creates a fully unlocked copy without mutating the original.")
#endif

// Enumerate all legal completed routes, proving all notebook stamps are
// reachable on every trail and that repeat routes do not award them twice.
func routes(_ trail: ExpeditionTrail, _ index: Int = 0,
            _ supplies: Int = ExpeditionRun.startingSupplies, _ choices: [String] = []) -> [[String]] {
    if index == trail.stops.count { return [choices] }
    return trail.stops[index].choices.filter { supplies + $0.supplyChange >= 0 }.flatMap {
        routes(trail, index + 1, min(ExpeditionRun.maxSupplies, supplies + $0.supplyChange), choices + [$0.id])
    }
}
var notebookPal = Pet()
for trail in ExpeditionTrail.allCases {
    for path in routes(trail) {
        assert(notebookPal.startExpedition(trail))
        let id = notebookPal.expeditions!.active!.id
        let previous = notebookPal.expeditions!.stamps(for: trail)
        for (index, choice) in path.enumerated() {
            assert(notebookPal.takeExpeditionChoice(choice, runID: id, stopIndex: index))
        }
        let current = notebookPal.expeditions!.stamps(for: trail)
        assert(current.isSuperset(of: previous))
        assert(Set(notebookPal.expeditions!.report!.newStamps!) == current.subtracting(previous))
        assert(notebookPal.expeditions!.isValid)
    }
    assert(notebookPal.expeditions!.stamps(for: trail) == Set(TrailStamp.allCases))
    assert(notebookPal.startExpedition(trail))
    let id = notebookPal.expeditions!.active!.id
    for (index, choice) in routes(trail).first!.enumerated() {
        assert(notebookPal.takeExpeditionChoice(choice, runID: id, stopIndex: index))
    }
    assert(notebookPal.expeditions!.report!.newStamps!.isEmpty)
}
assert(notebookPal.trophies.contains("Field notebook complete"))
assert(notebookPal.displaySpecimen(.riverGlass))
assert(notebookPal.habitatFind == .riverGlass)
assert(notebookPal.startExpedition(.creek))
let returning = notebookPal.expeditions!.active!.id
assert(notebookPal.returnFromExpedition(runID: returning))
assert(notebookPal.expeditions!.report!.newStamps == nil)
try PetPersistence.save(notebookPal, to: saveURL)
var reloadedNotebook = PetPersistence.load(from: saveURL).pet
assert(reloadedNotebook.habitatFind == .riverGlass)
assert(reloadedNotebook.trophies.contains("Field notebook complete"))
assert(reloadedNotebook.displaySpecimen(nil))
assert(reloadedNotebook.habitatFind == reloadedNotebook.lastExpeditionFind)
var emptyCabinet = Pet()
assert(emptyCabinet.startExpedition(.creek))
assert(!emptyCabinet.displaySpecimen(.riverGlass))
assert(emptyCabinet.habitatFind == nil)
// Original V2 saves omit both newly added optional fields.
var oldV2 = migrated
oldV2.expeditions!.stamps = nil
oldV2.expeditions!.displayedFind = nil
oldV2.expeditions!.report!.newStamps = nil
let oldV2Reloaded = try JSONDecoder().decode(Pet.self, from: JSONEncoder().encode(oldV2))
assert(oldV2Reloaded.expeditions!.finds == oldV2.expeditions!.finds)
assert(oldV2Reloaded.expeditions!.isValid)
print("All nine notebook stamps reachable; replay, pinning, and old V2 save tests passed.")



var chatty = Pet()
chatty.bond = 70
let firstLine = chatty.care(.pet)
let secondLine = chatty.care(.pet)
assert(firstLine != secondLine)
chatty.sleeping = true
assert(chatty.greeting().contains("dreaming"))
chatty.sleeping = false
chatty.scene = "Beach"
let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: chatty.lastVisit)!
assert(chatty.greeting(after: tomorrow).contains("sea air"))
chatty.scene = "Space"
assert(chatty.greeting(after: tomorrow).contains("stars"))
chatty.scene = "Meadow"
assert(chatty.greeting(after: tomorrow).contains("sit together"))
assert(migrated.games == 13 && migrated.wins == 5)
print("Companion personality and historical game-counter preservation passed.")


// Permanent achievement migration, including a broken streak, should not lose a trophy.
var trophyPet = Pet()
trophyPet.streak = 7
trophyPet.wins = 5
trophyPet.games = 9
trophyPet.visit(trophyPet.lastVisit.addingTimeInterval(3 * 86400))
assert(trophyPet.streak == 1)
assert(trophyPet.trophyIDs.contains("week"))
assert(trophyPet.trophyIDs.contains("legacy"))
assert(!trophyPet.trophies.contains("Game champion"))
try PetPersistence.save(trophyPet, to: saveURL)
let trophyReload = PetPersistence.load(from: saveURL).pet
assert(trophyReload.trophyIDs.isSuperset(of: ["week", "legacy"]))
assert(trophyReload.wins == 5 && trophyReload.games == 9)
assert(Pet.trophyCatalog.count == 25)
assert(Set(Pet.trophyCatalog.map(\.id)).count == 25)
var milestone = Pet()
milestone.level = 20; milestone.bond = 100; milestone.streak = 7
milestone.created = Date(timeIntervalSinceNow: -366*86400)
milestone.counts = Dictionary(uniqueKeysWithValues: Care.allCases.map { ($0.rawValue,100) })
milestone.games = 5; milestone.wins = 5
var field = ExpeditionProgress()
field.finds = Set(ExpeditionFind.allCases)
field.finishedTrails = Set(ExpeditionTrail.allCases)
field.stamps = Dictionary(uniqueKeysWithValues: ExpeditionTrail.allCases.map { ($0, Set(TrailStamp.allCases)) })
milestone.expeditions = field
milestone.rememberTrophies()
assert(milestone.trophyIDs == Set(Pet.trophyCatalog.map(\.id)))
print("All 25 trophies reachable; legacy trophies and broken-streak trophy persist.")


// Sleep is an exclusive gameplay state, preserving an unfinished outing.
var nap = Pet()
assert(nap.startExpedition(.creek))
let napRun = nap.expeditions!.active!
_ = nap.care(.sleep)
let sleepingXP = nap.xp, sleepingCount = nap.interactions
for action in Care.allCases where action != .sleep {
    _ = nap.care(action, snack: Snack.all[0])
    assert(nap.xp == sleepingXP && nap.interactions == sleepingCount && nap.sleeping)
}
assert(!nap.startExpedition(.bluff))
assert(!nap.takeExpeditionChoice("bridge", runID: napRun.id, stopIndex: 0))
assert(!nap.returnFromExpedition(runID: napRun.id))
assert(nap.expeditions!.active!.id == napRun.id && nap.expeditions!.active!.stopIndex == 0)
_ = nap.care(.sleep)
assert(!nap.sleeping && nap.takeExpeditionChoice("bridge", runID: napRun.id, stopIndex: 0))
print("Exclusive sleep state blocks every care and expedition action, then resumes.")


// Difficulty preserves default V1 behavior; all individual finds are reachable even on Expert.
assert(Pet().effectiveDifficulty == .balanced)
for difficulty in PalDifficulty.allCases {
    var sample = Pet()
    assert(sample.setDifficulty(difficulty))
    assert(sample.startExpedition(.cove))
    assert(sample.expeditions!.active!.supplies == difficulty.supplies)
    assert(!sample.setDifficulty(.relaxed))
    assert(sample.expeditions!.active!.narrative?.isEmpty == false)
    let run = sample.expeditions!.active!
    assert(sample.takeExpeditionChoice("shells", runID: run.id, stopIndex: 0))
    let story = sample.expeditions!.active!.narrative
    try PetPersistence.save(sample,to:saveURL)
    let reloaded = PetPersistence.load(from:saveURL).pet
    assert(reloaded.effectiveDifficulty == difficulty && reloaded.expeditions!.active!.narrative == story)
}
var conversational = Pet()
var responses = Set<String>(), previous = ""
for _ in 0..<100 {
    let line = conversational.care(.talk)
    assert(line != previous)
    responses.insert(line); previous = line
}
assert(responses.count >= 8)
print("All four difficulty settings, random nonrepeating narrative and persistence passed.")


// Customization presets are additive to old saves and survive relaunch.
var styled = Pet()
styled.skin = "Amethyst"; styled.accessory = "Top Hat"; styled.scene = "Beach"
assert(styled.saveOutfit(named:"  Evening stroll  "))
let look = styled.outfits!.first!
styled.skin = "Granite"; styled.scene = "Meadow"; styled.accessory = "None"
assert(styled.applyOutfit(look.id))
assert(styled.skin == "Amethyst" && styled.accessory == "Top Hat" && styled.scene == "Beach")
try PetPersistence.save(styled,to:saveURL)
let styledReloaded = PetPersistence.load(from:saveURL).pet
assert(styledReloaded.outfits == styled.outfits)
assert(styled.deleteOutfit(look.id) && styled.outfits?.isEmpty == true)
var repeatTrip=Pet()
for _ in 0..<2 {
    assert(repeatTrip.startExpedition(.creek))
    while let r=repeatTrip.expeditions?.active,let stop=r.nextStop {
        assert(repeatTrip.takeExpeditionChoice(stop.choices[1].id,runID:r.id,stopIndex:r.stopIndex))
    }
}
assert(repeatTrip.xp == 10, "Repeated empty trips should not farm XP")
print("Appearance presets, persisted customizations and no-repeat expedition XP passed.")

// Repeated instant actions cannot farm XP, bond, counts or journal entries.
var bounded = Pet()
let rewardTime = bounded.updated
_ = bounded.care(.pet, at: rewardTime)
let stableProgress = (bounded.xp, bounded.level, bounded.bond, bounded.interactions, bounded.journal.count)
for _ in 0..<1000 { _ = bounded.care(.pet, at: rewardTime) }
assert(bounded.xp == stableProgress.0 && bounded.level == stableProgress.1 && bounded.bond == stableProgress.2)
assert(bounded.interactions == stableProgress.3 && bounded.journal.count == stableProgress.4)
try PetPersistence.save(bounded,to:saveURL)
bounded = PetPersistence.load(from:saveURL).pet
_ = bounded.care(.pet, at: rewardTime.addingTimeInterval(29))
assert(bounded.xp == stableProgress.0)
_ = bounded.care(.pet, at: rewardTime.addingTimeInterval(31))
assert(bounded.xp == stableProgress.0 + 4)
_ = bounded.care(.sleep, at: rewardTime.addingTimeInterval(31))
assert(bounded.sleeping)
_ = bounded.care(.sleep, at: rewardTime.addingTimeInterval(31))
assert(!bounded.sleeping)
let beforeBad = try Data(contentsOf:saveURL)
var invalid = bounded
invalid.name = ""
do { try PetPersistence.save(invalid,to:saveURL); assertionFailure("Invalid state written") } catch {}
assert(try! Data(contentsOf:saveURL) == beforeBad)
print("Persisted cooldown, immediate wake, invalid-write rejection passed.")
