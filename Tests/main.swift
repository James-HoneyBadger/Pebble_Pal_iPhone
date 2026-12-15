import Foundation
var p = Pet()
let t = p.updated
p.advance(to:t.addingTimeInterval(3600))
assert(abs(p.happiness - 44) < 0.001)
assert(abs(p.fullness - 41.2) < 0.001)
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
assert(p.interactions == n && !p.play(win:true))
p.energy = 0
p.advance(to:p.updated.addingTimeInterval(3600))
assert(p.energy == 100)
_ = p.care(.sleep)
assert(p.play(win:true) && p.wins == 1)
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
