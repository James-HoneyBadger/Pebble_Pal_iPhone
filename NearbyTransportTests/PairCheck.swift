import Foundation
import MultipeerConnectivity
@main struct PairCheck {
    @MainActor static func main() async {
        let args = CommandLine.arguments
        guard args.count == 3, let role = NearbyRole(rawValue:args[1]) else { exit(2) }
        let visit = NearbySession(service:args[2])
        var pet = Pet(); pet.name = role == .host ? "QA Host" : "QA Guest"
        let expected = role == .host ? "QA Guest" : "QA Host"
        let saved = try! JSONEncoder().encode(pet)
        func wait(_ label: String, seconds: Int = 30, _ predicate: () -> Bool) async {
            for _ in 0..<(seconds*10) {
                if predicate() { print("PASS",label); fflush(stdout); return }
                try? await Task.sleep(nanoseconds:100_000_000)
            }
            print("FAIL",label,visit.status); fflush(stdout); exit(1)
        }
        visit.start(role,pal:NearbyPal(pet))
        if role == .host {
            await wait("host received invitation") { visit.pendingPeer != nil }
            visit.answer(true)
        } else {
            await wait("guest discovered unique QA host") { visit.peers.count == 1 }
            visit.invite(visit.peers[0])
        }
        await wait("encrypted session introduction") { visit.peerPal?.nickname == expected }
        if role == .host { visit.begin(.creek) }
        await wait("shared outing started") { visit.outing?.trail == .creek }
        for index in 0..<4 {
            await wait("shared stop \(index)") { (visit.outing?.choices.count ?? -1) >= index }
            if let run = visit.outing, run.choices.count == index, run.nextRole == role {
                let choice = run.trail.stops[index].choices.first { run.supplies + $0.supplyChange >= 0 }!
                visit.choose(choice)
            }
            await wait("shared stop \(index) completed") { (visit.outing?.choices.count ?? -1) > index }
        }
        guard let run=visit.outing,run.valid,run.completed else { exit(1) }
        print("OUTING",run.choices.map(\.choice).joined(separator:","),run.supplies,run.finds.map(\.rawValue).joined(separator:","))
        if role == .guest { visit.gesture(.smile); await wait("guest received wave") { visit.status.contains("sent a friendly wave") && visit.status.contains("QA Host") } }
        else { await wait("host received smile") { visit.status.contains("sent a friendly smile") && visit.status.contains("QA Guest") }; visit.gesture(.wave); try? await Task.sleep(nanoseconds:1_000_000_000) }
        let encoder=JSONEncoder(); encoder.outputFormatting = .sortedKeys
        let old=try! JSONDecoder().decode(Pet.self,from:saved)
        guard (try! encoder.encode(old)) == (try! encoder.encode(pet)) else { exit(1) }
        visit.stop()
        print("PASS local pet unchanged and session ended")
    }
}
