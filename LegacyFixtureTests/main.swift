import Foundation
let folder=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
defer { try? FileManager.default.removeItem(at:folder) }
for filename in ["1.0-build2.json","1.1-build3.json"] {
    let fixture=URL(fileURLWithPath:"LegacyFixtureTests/Fixtures/"+filename)
    let before=try Data(contentsOf:fixture)
    let baseline=try JSONSerialization.jsonObject(with:before) as! [String:Any]
    let url=folder.appendingPathComponent(filename)
    try before.write(to:url)
    let loaded=PetPersistence.load(from:url)
    precondition(!loaded.unreadable && !loaded.recovered && loaded.pet.name=="Legacy Clover")
    try PetPersistence.save(loaded.pet,to:url)
    let after=try JSONSerialization.jsonObject(with:Data(contentsOf:url)) as! [String:Any]
    for (key,value) in baseline {
        guard let actual=after[key] else { fatalError("Lost key: "+key) }
        precondition(NSDictionary(dictionary:["value":value]) == NSDictionary(dictionary:["value":actual]),"Changed legacy field: "+key)
    }
    let backup=try Data(contentsOf:PetPersistence.backup(url))
    precondition(backup==before,"Historical bytes not preserved in backup")
    try Data("corrupt".utf8).write(to:url)
    let recovered=PetPersistence.load(from:url)
    precondition(recovered.recovered && !recovered.unreadable && recovered.pet.name==loaded.pet.name)
    print("PASS",filename,baseline.count,"legacy fields, byte-exact backup, corruption recovery")
}
