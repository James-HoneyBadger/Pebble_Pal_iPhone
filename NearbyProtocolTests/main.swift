import Foundation
var checks=0
func require(_ p:@autoclosure()->Bool){checks+=1;precondition(p())}
var total=0
for trail in ExpeditionTrail.allCases {
    for mask in 0..<16 {
        var host=NearbyOuting(trail:trail),guest=host
        for i in 0..<4 {
            let option=trail.stops[i].choices[(mask>>i)&1]
            let role=host.nextRole
            let wrong=NearbyChoice(runID:host.id,index:i,choice:option.id,role:role == .host ? .guest:.host)
            require(!host.take(wrong))
            let stale=NearbyChoice(runID:UUID(),index:i,choice:option.id,role:role)
            require(!host.take(stale))
            let choice=NearbyChoice(runID:host.id,index:i,choice:option.id,role:role)
            let legal=host.supplies+option.supplyChange>=0
            require(host.take(choice)==legal)
            if !legal { break }
            require(!host.take(choice))
            let encoded=try NearbyPacket(kind:.outing,outing:host).encode()
            let decoded=NearbyPacket.decode(encoded)
            require(decoded?.outing==host)
            guest=decoded!.outing!
            require(guest==host && guest.valid)
            total+=1
        }
    }
}
let pal=NearbyPal(Pet())
let hello=try NearbyPacket(kind:.hello,pal:pal).encode()
require(NearbyPacket.decode(hello)?.pal==pal)
require(NearbyPacket.decode(Data(repeating:0,count:4097))==nil)
require(NearbyPacket.decode(Data("not JSON".utf8))==nil)
require(NearbyPacket.decode(Data("{\"version\":99,\"kind\":\"goodbye\"}".utf8))==nil)
for action in NearbyGesture.allCases {
    let d=try NearbyPacket(kind:.gesture,gesture:action).encode()
    require(NearbyPacket.decode(d)?.gesture==action)
}
print("Nearby wire/state prototype:",checks,"checks passed;",total,"legal shared path steps; malformed, oversized, stale and wrong-turn packets rejected.")
