import Foundation
import MultipeerConnectivity
@main struct NegativeCheck {
    @MainActor static func main() async {
        let args=CommandLine.arguments
        guard args.count==4,let role=NearbyRole(rawValue:args[1]) else { exit(2) }
        let visit=NearbySession(service:args[2]), mode=args[3]
        let pet=Pet()
        let initial=try! JSONEncoder().encode(pet)
        func wait(_ label:String,seconds:Int=40,_ predicate:()->Bool) async {
            for _ in 0..<(seconds*10) {
                if predicate() { print("PASS",label); fflush(stdout); return }
                try? await Task.sleep(nanoseconds:100_000_000)
            }
            print("FAIL",label,visit.status); fflush(stdout); exit(1)
        }
        visit.start(role,pal:NearbyPal(pet))
        if role == .host {
            await wait("invitation received") { visit.pendingPeer != nil }
            visit.answer(mode != "decline")
        } else {
            await wait("QA host found") { visit.peers.count==1 }
            visit.invite(visit.peers[0])
        }
        if mode == "decline" {
            if role == .host {
                await wait("host declined without revealing pet") { visit.peerPal==nil && visit.pendingPeer==nil && visit.role == .host }
                try? await Task.sleep(nanoseconds:2_000_000_000)
            } else {
                await wait("guest disconnected without peer data") { visit.role==nil && visit.peerPal==nil }
            }
        } else {
            await wait("session connected") { visit.peerPal != nil }
            if role == .guest { visit.stop() }
            else { await wait("remote disconnect cleaned state") { visit.role==nil && visit.peerPal==nil && visit.outing==nil } }
        }
        visit.stop()
        guard visit.role==nil,visit.peerPal==nil,visit.outing==nil,visit.pendingPeer==nil,visit.peers.isEmpty else { exit(1) }
        let decoder=JSONDecoder(),encoder=JSONEncoder();encoder.outputFormatting=[.sortedKeys]
        guard (try! encoder.encode(decoder.decode(Pet.self,from:initial))) == (try! encoder.encode(pet)) else { exit(1) }
        print("PASS session cleanup and unchanged local pet")
    }
}
