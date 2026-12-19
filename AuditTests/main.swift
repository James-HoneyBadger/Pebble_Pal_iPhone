import Foundation
var checks = 0
var failures = 0
func check(_ p: @autoclosure () -> Bool, _ description: String) {
    checks += 1
    if !p() { failures += 1; print("FAIL", description) }
}
func same(_ a: Pet, _ b: Pet) -> Bool {
    let e = JSONEncoder(); e.outputFormatting = [.sortedKeys]
    // Set encodings may reorder; compare all stable state via field comparisons independently.
    return a.name == b.name && a.level == b.level && a.xp == b.xp && a.streak == b.streak &&
           a.bond == b.bond && a.happiness == b.happiness && a.fullness == b.fullness &&
           a.energy == b.energy && a.cleanliness == b.cleanliness && a.sleeping == b.sleeping &&
           a.counts == b.counts && a.wins == b.wins && a.games == b.games &&
           a.created == b.created && a.updated == b.updated && a.lastVisit == b.lastVisit &&
           a.scene == b.scene && a.skin == b.skin && a.accessory == b.accessory &&
           a.difficulty == b.difficulty && a.outfits == b.outfits && a.earnedTrophies == b.earnedTrophies &&
           a.lastCareRewards == b.lastCareRewards && a.lastNarratives == b.lastNarratives &&
           a.journal.map{$0.id} == b.journal.map{$0.id} &&
           a.expeditions?.active?.id == b.expeditions?.active?.id &&
           a.expeditions?.active?.stopIndex == b.expeditions?.active?.stopIndex &&
           a.expeditions?.active?.supplies == b.expeditions?.active?.supplies &&
           a.expeditions?.active?.carried == b.expeditions?.active?.carried &&
           a.expeditions?.active?.narrative == b.expeditions?.active?.narrative &&
           a.expeditions?.finds == b.expeditions?.finds &&
           a.expeditions?.finishedTrails == b.expeditions?.finishedTrails &&
           a.expeditions?.stamps == b.expeditions?.stamps &&
           a.expeditions?.displayedFind == b.expeditions?.displayedFind &&
           a.expeditions?.lastFind == b.expeditions?.lastFind &&
           a.expeditions?.report?.xp == b.expeditions?.report?.xp &&
           a.expeditions?.report?.completed == b.expeditions?.report?.completed &&
           a.expeditions?.report?.newFinds == b.expeditions?.report?.newFinds
}
let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: folder) }
let url = folder.appendingPathComponent("pet.json")
var paths = 0, earlyReturns = 0, rejected = 0
for difficulty in PalDifficulty.allCases {
for trail in ExpeditionTrail.allCases {
    var reachable = Set<ExpeditionFind>()
    var stamps = Set<TrailStamp>()
    var validFull = 0
    var maxFinds = 0
    for mask in 0..<16 {
        for prefix in 0...4 {
            var p = Pet()
            check(p.setDifficulty(difficulty), "select difficulty")
            check(p.startExpedition(trail), "start")
            let id = p.expeditions!.active!.id
            check(!p.startExpedition(trail), "reject duplicate start")
            var supplies = difficulty.supplies, expected: [ExpeditionFind] = [], valid = true
            for i in 0..<prefix {
                let choice = trail.stops[i].choices[(mask >> i) & 1]
                let legal = supplies + choice.supplyChange >= 0
                check(p.takeExpeditionChoice(choice.id, runID: UUID(), stopIndex: i) == false, "stale ID")
                check(p.takeExpeditionChoice(choice.id, runID: id, stopIndex: i) == legal, "choice legality")
                if !legal { rejected += 1; valid = false; break }
                supplies = min(7,supplies + choice.supplyChange)
                if let found = choice.find { expected.append(found) }
                check(!p.takeExpeditionChoice(choice.id, runID: id, stopIndex: i), "stale stop")
                if let run = p.expeditions!.active {
                    check(run.supplies == supplies && run.carried == expected && run.stopIndex == i+1, "choice state")
                }
                try PetPersistence.save(p,to:url)
                let reloaded = PetPersistence.load(from:url)
                check(!reloaded.unreadable && same(p,reloaded.pet), "mid-outing persistence")
                p = reloaded.pet
            }
            guard valid else { continue }
            if prefix < 4 {
                check(p.returnFromExpedition(runID:id), "early return")
                earlyReturns += 1
            } else {
                validFull += 1
                reachable.formUnion(expected)
                maxFinds = max(maxFinds,expected.count)
                stamps.formUnion(p.expeditions!.stamps(for:trail))
            }
            paths += 1
            check(p.expeditions!.active == nil && p.expeditions!.report!.completed == (prefix == 4),"finish state")
            check(p.expeditions!.finds == Set(expected),"bank exactly collected finds")
            check(p.expeditions!.report!.xp == expected.count*4 + (prefix == 4 ? 10 : 0),"independent XP")
            check(!p.returnFromExpedition(runID:id),"duplicate finish rejected")
            check(p.expeditions!.isValid,"valid completed progress")
        }
    }
    print("ROUTE", difficulty.rawValue, trail.rawValue, "feasible full paths",validFull,"/16, max finds/trip",maxFinds,"reachable",reachable.count,"/4, stamps",stamps.count,"/3")
    check(reachable.count == 4, "all individual finds reachable")
    if difficulty == .balanced { check(stamps.count == 3, "all original stamps reachable") }
}
}
print("ROUTE CASES", paths, "early-return",earlyReturns,"blocked prefixes",rejected)
var state: UInt64 = 0x8ba31e
func rng(_ upper: Int) -> Int { state = state &* 6364136223846793005 &+ 1; return Int((state >> 32) % UInt64(upper)) }
var pet = Pet(), visits=0, care=0, trips=0
for i in 0..<100_000 {
    switch rng(15) {
    case 0:
        pet.visit(pet.updated.addingTimeInterval(Double(rng(100000)))); visits += 1
    case 1:
        _ = pet.startExpedition(ExpeditionTrail.allCases[rng(3)])
    case 2,3:
        if let run=pet.expeditions?.active,let stop=run.nextStop {
            _ = pet.takeExpeditionChoice(stop.choices[rng(stop.choices.count)].id,runID:run.id,stopIndex:run.stopIndex); trips += 1
        }
    case 4:
        if let run=pet.expeditions?.active { _ = pet.returnFromExpedition(runID:run.id) }
    case 5:
        _ = pet.displaySpecimen(ExpeditionFind.allCases[rng(12)])
    case 12: _ = pet.setDifficulty(PalDifficulty.allCases[rng(4)])
    case 13: _ = pet.saveOutfit(named: "Look \(i)")
    case 14: if let id=pet.outfits?.first?.id { _ = pet.deleteOutfit(id) }
    default:
        let action=Care.allCases[rng(Care.allCases.count)]
        _ = pet.care(action,snack:Snack.all[rng(Snack.all.count)], at:pet.updated.addingTimeInterval(Double(rng(120)))); care += 1
    }
    check([pet.happiness,pet.fullness,pet.energy,pet.cleanliness,pet.bond].allSatisfy{(0...100).contains($0)}, "bounded meters")
    check(pet.xp >= 0 && pet.xp < pet.neededXP && pet.level > 0,"XP invariants")
    check(pet.expeditions?.isValid != false,"route state invariants")
    check(pet.journal.count <= 150,"journal cap")
    if i % 100 == 0 {
        try PetPersistence.save(pet,to:url)
        let result = PetPersistence.load(from:url)
        check(!result.unreadable && !result.recovered && same(pet,result.pet),"random persistence")
        pet=result.pet
    }
}
print("FUZZ",100_000,"steps",care,"care",trips,"trail selections",visits,"visits")

var grind=Pet()
for _ in 0..<1000 { _=grind.care(.pet) }
check(grind.level == 1 && grind.xp == 4 && grind.bond == 15 && grind.interactions == 1, "instant care exploit blocked")
print("GRIND",1000,"instant pet taps -> level",grind.level,"XP",grind.xp,"bond",grind.bond,"journal",grind.journal.count)
var repeatTrail=Pet()
for _ in 0..<100 {
    _=repeatTrail.startExpedition(.creek)
    while let run=repeatTrail.expeditions?.active, let stop=run.nextStop { _=repeatTrail.takeExpeditionChoice(stop.choices[1].id,runID:run.id,stopIndex:run.stopIndex) }
}
check(repeatTrail.xp == 10 && repeatTrail.bond == 13, "duplicate empty trips do not farm progress")
print("GRIND",100,"zero-find full trips -> level",repeatTrail.level,"XP",repeatTrail.xp,"bond",repeatTrail.bond,"finds",repeatTrail.expeditions!.finds.count)
var trophy=Pet();trophy.streak=7
print("TROPHY before missed day",trophy.trophies)
trophy.visit(trophy.lastVisit.addingTimeInterval(86400*3))
print("TROPHY after missed day",trophy.trophies)
check(trophy.trophyIDs.contains("week"), "broken streak trophy retained")
var corrupt=Pet(); corrupt.name=""; corrupt.games = -1;corrupt.wins=99;corrupt.streak = -7;corrupt.counts=["Feed":-1]
let original = try Data(contentsOf:url)
do { try PetPersistence.save(corrupt,to:url); check(false,"invalid save accepted") } catch { check(true,"invalid save rejected") }
check((try! Data(contentsOf:url)) == original,"valid primary preserved")
try JSONEncoder().encode(corrupt).write(to:url)
let loaded = PetPersistence.load(from:url)
check(loaded.recovered && !loaded.unreadable,"semantic damage recovered from backup")
print("CHECKS",checks,"FAILURES",failures)
if failures != 0 { exit(1) }
