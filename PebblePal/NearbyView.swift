import SwiftUI
import MultipeerConnectivity

/// A visit is explicitly opt-in and session-only. It has no access to PetStore.
@MainActor final class NearbySession: NSObject, ObservableObject {
    @Published private(set) var role: NearbyRole?
    @Published private(set) var peers: [MCPeerID] = []
    @Published private(set) var peerPal: NearbyPal?
    @Published private(set) var pendingPeer: MCPeerID?
    @Published private(set) var outing: NearbyOuting?
    @Published private(set) var status = "Choose how to meet a nearby pal."
    private var session: MCSession?
    private var advertiser: MCNearbyServiceAdvertiser?
    private var browser: MCNearbyServiceBrowser?
    private var expectedPeer: MCPeerID?
    private var invitation: ((Bool, MCSession?) -> Void)?
    private var ownPal: NearbyPal?
    private var timeout: Task<Void,Never>?
    private let service: String
    init(service: String = "pebble-pal-v2") { self.service = service; super.init() }

    func start(_ role: NearbyRole, pal: NearbyPal) {
        stop()
        guard pal.valid else { status = "Your pal's name or appearance cannot be shared."; return }
        self.role = role
        ownPal = pal
        let peer = MCPeerID(displayName: "Pal-" + String(UUID().uuidString.prefix(6)))
        let created = MCSession(peer: peer, securityIdentity: nil, encryptionPreference: .required)
        session = created
        created.delegate = self
        if role == .host {
            let a = MCNearbyServiceAdvertiser(peer: peer, discoveryInfo: nil, serviceType: service)
            advertiser = a; a.delegate = self
            a.startAdvertisingPeer()
            status = "Hosting as " + peer.displayName + ". Accept only someone you know."
        } else {
            let b = MCNearbyServiceBrowser(peer: peer, serviceType: service)
            browser = b; b.delegate = self
            b.startBrowsingForPeers()
            status = "Looking for hosts. Ask your friend for their displayed code."
        }
    }
    func invite(_ peer: MCPeerID) {
        guard role == .guest, expectedPeer == nil, peers.contains(peer), let session, let browser else { return }
        expectedPeer = peer
        status = "Waiting for your friend to accept…"
        browser.stopBrowsingForPeers()
        browser.invitePeer(peer, to: session, withContext: nil, timeout: 25)
        armTimeout()
    }
    func answer(_ accepted: Bool) {
        guard let invitation, let peer = pendingPeer else { return }
        self.invitation = nil; pendingPeer = nil
        if accepted, role == .host, let session {
            expectedPeer = peer
            advertiser?.stopAdvertisingPeer()
            status = "Connecting…"
            invitation(true,session)
            armTimeout()
        } else { invitation(false,nil); status = "Invitation declined. Still hosting." }
    }
    private func armTimeout() {
        timeout?.cancel()
        timeout = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 30_000_000_000)
            if !Task.isCancelled, let self, self.peerPal == nil { self.stop("Connection timed out. Try again.") }
        }
    }
    func stop(_ message: String = "Visit ended. Your own pet is unchanged.") {
        timeout?.cancel(); timeout = nil
        invitation?(false,nil); invitation = nil; pendingPeer = nil
        advertiser?.stopAdvertisingPeer(); advertiser?.delegate = nil; advertiser = nil
        browser?.stopBrowsingForPeers(); browser?.delegate = nil; browser = nil
        session?.delegate = nil; session?.disconnect(); session = nil
        role = nil; expectedPeer = nil; peerPal = nil; peers = []; outing = nil; ownPal = nil
        status = message
    }
    @discardableResult private func send(_ packet: NearbyPacket) -> Bool {
        guard let session, let peer = expectedPeer, session.connectedPeers == [peer] else { return false }
        do { try session.send(packet.encode(), toPeers: [peer], with: .reliable); return true }
        catch { stop("The connection was lost. No local progress was changed."); return false }
    }
    func gesture(_ gesture: NearbyGesture) {
        guard peerPal != nil, send(NearbyPacket(kind: .gesture,gesture: gesture)) else { return }
        status = "You sent a friendly " + gesture.rawValue + "."
    }
    func begin(_ trail: ExpeditionTrail) {
        guard role == .host, peerPal != nil, outing == nil || outing?.completed == true else { return }
        let new = NearbyOuting(trail: trail)
        if send(NearbyPacket(kind: .outing,outing: new)) { outing = new }
    }
    func choose(_ choice: ExpeditionChoice) {
        guard let role, peerPal != nil, var next = outing else { return }
        let action = NearbyChoice(runID: next.id,index: next.choices.count,choice: choice.id,role: role)
        guard next.take(action), send(NearbyPacket(kind: .choice,choice: action)) else { return }
        outing = next
    }
    private func receive(_ packet: NearbyPacket) {
        if peerPal == nil {
            guard packet.kind == .hello, let pal = packet.pal else { stop("Unexpected message. Visit closed."); return }
            peerPal = pal; timeout?.cancel(); timeout = nil
            status = "You are visiting " + pal.nickname + "."
            return
        }
        switch packet.kind {
        case .hello: stop("Unexpected repeated introduction. Visit closed.")
        case .goodbye: stop("Your friend left the visit.")
        case .gesture:
            if let gesture = packet.gesture { status = (peerPal?.nickname ?? "Your friend") + " sent a friendly " + gesture.rawValue + "." }
        case .outing:
            guard role == .guest, let run = packet.outing, run.choices.isEmpty, outing == nil || outing?.completed == true else { stop("Unexpected outing. Visit closed."); return }
            outing = run
        case .choice:
            guard let role, let action = packet.choice, action.role != role, var next = outing, next.take(action) else { stop("Invalid outing choice. Visit closed."); return }
            outing = next
        }
    }
}
extension NearbySession: MCNearbyServiceAdvertiserDelegate, MCNearbyServiceBrowserDelegate, MCSessionDelegate {
    nonisolated func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        Task { @MainActor in
            guard self.advertiser === advertiser, self.role == .host, self.invitation == nil, self.expectedPeer == nil else { invitationHandler(false,nil); return }
            self.pendingPeer = peerID; self.invitation = invitationHandler
            self.status = "A nearby player wants to visit."
        }
    }
    nonisolated func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer error: Error) {
        Task { @MainActor in if self.advertiser === advertiser { self.stop("Could not host. Check Local Network permission.") } }
    }
    nonisolated func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String:String]?) {
        Task { @MainActor in
            guard self.browser === browser, self.expectedPeer == nil, !self.peers.contains(peerID), self.peers.count < 20 else { return }
            self.peers.append(peerID)
        }
    }
    nonisolated func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        Task { @MainActor in if self.browser === browser { self.peers.removeAll { $0 == peerID } } }
    }
    nonisolated func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: Error) {
        Task { @MainActor in if self.browser === browser { self.stop("Could not look for hosts. Check Local Network permission.") } }
    }
    nonisolated func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        Task { @MainActor in
            guard self.session === session else { return }
            guard self.expectedPeer == peerID else { self.stop("Unexpected connection. Visit closed."); return }
            switch state {
            case .connected:
                guard let pal = self.ownPal, self.send(NearbyPacket(kind:.hello,pal:pal)) else { self.stop("Could not introduce your pal."); return }
            case .notConnected: self.stop("Your friend disconnected. Your pet is unchanged.")
            case .connecting: self.status = "Connecting…"
            @unknown default: self.stop("Unknown connection state.")
            }
        }
    }
    nonisolated func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        // Decode only bounded, typed packets; no incoming save or file is accepted.
        let packet = NearbyPacket.decode(data)
        Task { @MainActor in
            guard self.session === session, self.expectedPeer == peerID else { return }
            guard let packet else { self.stop("Invalid message. Visit closed."); return }
            self.receive(packet)
        }
    }
    nonisolated func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) { stream.close() }
    nonisolated func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) { progress.cancel() }
    nonisolated func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {}
}

struct NearbyView: View {
    let pal: NearbyPal
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @StateObject private var visit = NearbySession()
    var body: some View {
        NavigationStack {
            List {
                Section {
                    if visit.role == nil {
                        Button("Host a visit") { visit.start(.host,pal:pal) }.accessibilityIdentifier("nearbyHost")
                        Button("Join a friend") { visit.start(.guest,pal:pal) }.accessibilityIdentifier("nearbyJoin")
                        Text(visit.status).accessibilityIdentifier("nearbyStatus")
                        Text("Optional local visits share only your pal's nickname and look. No account, internet service, or shared save.")
                            .font(.subheadline)
                    } else if let pending = visit.pendingPeer {
                        Text("Invitation from " + pending.displayName)
                        Button("Accept invitation") { visit.answer(true) }
                        Button("Decline invitation",role:.cancel) { visit.answer(false) }
                    } else if visit.role == .guest && visit.peerPal == nil {
                        ForEach(visit.peers,id:\.self) { peer in Button(peer.displayName) { visit.invite(peer) } }
                    }
                    if visit.role != nil {
                        Text(visit.status).accessibilityIdentifier("nearbyStatus")
                        Button("End visit",role:.destructive) { visit.stop() }
                    }
                }
                if let friend = visit.peerPal {
                    Section("Meet " + friend.nickname) {
                        Text(friend.skin + " · " + friend.accessory)
                        Button("Wave") { visit.gesture(.wave) }
                        Button("Smile") { visit.gesture(.smile) }
                        Button("Friendly pat") { visit.gesture(.friendlyPat) }
                    }
                    Section("Cooperative outing") {
                        if let run = visit.outing {
                            Text(run.trail.title)
                            Text("\(run.choices.count)/\(run.trail.stops.count) stops · \(run.supplies) supplies")
                            if run.completed { Text("A lovely walk together! Finds: " + run.finds.map(\.name).joined(separator:", ")) }
                            else {
                                Text(run.nextRole == visit.role ? "Your turn" : "Your friend's turn")
                                ForEach(run.trail.stops[run.choices.count].choices) { choice in
                                    Button(choice.title) { visit.choose(choice) }
                                        .disabled(run.nextRole != visit.role || run.supplies+choice.supplyChange < 0)
                                }
                            }
                        }
                        if visit.role == .host && (visit.outing == nil || visit.outing?.completed == true) {
                            ForEach(ExpeditionTrail.allCases) { trail in Button(trail.title) { visit.begin(trail) } }
                        }
                        Text("Shared outings are just for this visit. They never alter either player's saved pet.").font(.caption)
                    }
                }
            }
            .navigationTitle("Nearby pals")
            .toolbar { ToolbarItem(placement:.confirmationAction) { Button("Done") { visit.stop(); dismiss() } } }
            .onDisappear { visit.stop() }
            .onChange(of:phase) { _,state in if state == .background { visit.stop("Visit ended when the app left the foreground.") } }
        }
    }
}
