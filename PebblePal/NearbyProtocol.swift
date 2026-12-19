import Foundation

// A deliberately small wire protocol: peer messages never include the local pet save,
// device name, contact data, coordinates, or arbitrary chat text.
enum NearbyRole: String, Codable { case host, guest }
enum NearbyGesture: String, Codable, CaseIterable { case wave, smile, friendlyPat }
struct NearbyPal: Codable, Equatable {
    let nickname: String
    let skin: String
    let accessory: String
    init(_ pet: Pet) {
        nickname=String(pet.name.prefix(30));skin=String(pet.skin.prefix(30));accessory=String(pet.accessory.prefix(30))
    }
    var valid: Bool {
        !nickname.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty &&
        [nickname,skin,accessory].allSatisfy { $0.count<=30 && !$0.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) }) }
    }
}
struct NearbyChoice: Codable, Equatable {
    let runID: UUID
    let index: Int
    let choice: String
    let role: NearbyRole
}
struct NearbyOuting: Codable, Equatable {
    let id: UUID
    let trail: ExpeditionTrail
    private(set) var choices: [NearbyChoice] = []
    init(trail: ExpeditionTrail,id: UUID=UUID()) { self.id=id;self.trail=trail }
    var nextRole: NearbyRole { choices.count.isMultiple(of:2) ? .host:.guest }
    var completed: Bool { choices.count == trail.stops.count }
    var supplies: Int {
        choices.reduce(6) { supplies, choice in
            guard trail.stops.indices.contains(choice.index),
                  let option=trail.stops[choice.index].choices.first(where:{$0.id==choice.choice}) else { return supplies }
            return min(7,supplies+option.supplyChange)
        }
    }
    var finds: [ExpeditionFind] {
        choices.compactMap { choice in
            guard trail.stops.indices.contains(choice.index) else { return nil }
            return trail.stops[choice.index].choices.first(where:{$0.id==choice.choice})?.find
        }
    }
    mutating func take(_ choice: NearbyChoice) -> Bool {
        guard !completed, choice.runID==id, choice.role==nextRole, choice.index==choices.count,
              trail.stops.indices.contains(choice.index),
              let option=trail.stops[choice.index].choices.first(where:{$0.id==choice.choice}),
              supplies+option.supplyChange>=0 else { return false }
        choices.append(choice)
        return true
    }
    var valid: Bool {
        guard choices.count<=trail.stops.count else { return false }
        var replay=NearbyOuting(trail:trail,id:id)
        for choice in choices { guard replay.take(choice) else { return false } }
        return replay == self
    }
}
struct NearbyPacket: Codable {
    enum Kind: String,Codable { case hello, gesture, outing, choice, goodbye }
    let version: Int
    let kind: Kind
    let pal: NearbyPal?
    let gesture: NearbyGesture?
    let outing: NearbyOuting?
    let choice: NearbyChoice?
    init(kind:Kind,pal:NearbyPal?=nil,gesture:NearbyGesture?=nil,outing:NearbyOuting?=nil,choice:NearbyChoice?=nil) {
        version=1;self.kind=kind;self.pal=pal;self.gesture=gesture;self.outing=outing;self.choice=choice
    }
    var valid: Bool {
        guard version==1 else { return false }
        switch kind {
        case .hello: return pal?.valid == true && gesture==nil && outing==nil && choice==nil
        case .gesture: return pal==nil && gesture != nil && outing==nil && choice==nil
        case .outing: return pal==nil && gesture==nil && outing?.valid == true && choice==nil
        case .choice: return pal==nil && gesture==nil && outing==nil && choice.map{$0.index>=0 && $0.index<4 && $0.choice.count<=30} == true
        case .goodbye: return pal==nil && gesture==nil && outing==nil && choice==nil
        }
    }
    func encode() throws -> Data {
        guard valid else { throw CocoaError(.coderInvalidValue) }
        let data=try JSONEncoder().encode(self)
        guard data.count<=4096 else { throw CocoaError(.coderInvalidValue) }
        return data
    }
    static func decode(_ data:Data) -> NearbyPacket? {
        guard data.count<=4096,let packet=try? JSONDecoder().decode(Self.self,from:data),packet.valid else { return nil }
        return packet
    }
}
