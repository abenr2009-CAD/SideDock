import Foundation
import Minimuxer
import Network
import Observation
import UIKit

/// The local connection to this iPhone. The loopback tunnel comes from another app: WireGuard with
/// SideStore's tunnel file, or LocalDevVPN for people who still have it. WireGuard needs a small
/// server on this iPhone to talk to, which SideDock runs while it is using the connection.
@MainActor
@Observable
final class LocalVPNService {
    static let shared = LocalVPNService()
    private(set) var externalTunnelConnected = false
    private(set) var lastError: String?
    var isConnectionReady: Bool { externalConnected }
    var externalInstalled: Bool { UIApplication.shared.canOpenURL(Self.externalURL) }
    var externalConnected: Bool {
        Minimuxer.shared.network.activeInterfaces.contains {
            $0.name.lowercased().hasPrefix("utun") && $0.ip.hasPrefix("10.7.")
        }
    }
    /// The address in SideStore's WireGuard tunnel file. LocalDevVPN uses a different one.
    private nonisolated static let wireGuardAddress = "10.7.0.10"
    private nonisolated static let devicePeer = "10.7.0.1"
    private var usesWireGuard: Bool {
        Minimuxer.shared.network.activeInterfaces.contains {
            $0.name.lowercased().hasPrefix("utun") && $0.ip == Self.wireGuardAddress
        }
    }
    static let externalURL = URL(string: "localdevvpn://enable?scheme=sidestore")!
    static let wireGuardStoreURL = URL(string: "https://apps.apple.com/app/wireguard/id1441195209")!
    static let wireGuardTunnelURL = URL(string: "https://github.com/SideStore/SideStore/releases/download/0.3.1/SideStore.conf")!
    private var leases: Set<UUID> = []
    private var connectionTask: Task<Void, Error>?
    var isBusy: Bool { !leases.isEmpty }
    var statusLabel: String { externalTunnelConnected ? "Connected" : "Not connected" }

    private init() {
        // The built-in VPN was removed; forget its old mode choice.
        UserDefaults.standard.removeObject(forKey: "sidedock.connection.mode")
    }

    func refreshStatus() async {
        // Network interface changes can lag behind the app switch that starts the tunnel.
        externalTunnelConnected = externalConnected
    }

    func acquire() async throws -> UUID {
        return try await SideDockDiagnostics.perform(DiagnosticsStore.operationID == nil ? .connection : DiagnosticsStore.operation, stage: .localConnection) {
            return try await performAcquire()
        }
    }

    private func performAcquire() async throws -> UUID {
        let lease = UUID()
        leases.insert(lease)
        do {
            if connectionTask == nil {
                connectionTask = Task { try await connect() }
            }
            try await connectionTask!.value
            try Task.checkCancellation()
            return lease
        } catch {
            lastError = readable(error)
            release(lease)
            throw LocalVPNError.connection(lastError ?? error.localizedDescription)
        }
    }

    func release(_ lease: UUID) {
        leases.remove(lease)
        guard leases.isEmpty else { return }
        connectionTask?.cancel(); connectionTask = nil
    }

    func withConnection<T>(_ operation: () async throws -> T) async throws -> T {
        let lease = try await acquire()
        defer { release(lease) }
        return try await operation()
    }

    private func connect() async throws {
        try Task.checkCancellation()
        // Interface addresses are a UI hint; verify the paired device itself.
        try await prepareDeviceConnection()
    }

    private func prepareDeviceConnection() async throws {
        UserDefaults.standard.set(true, forKey: "useLocalVPN")
        ConnectionConfig.shared.useLocalVPN = true
        guard let pairing = PairingFileManager.shared.fetchPairingFile() else { throw LocalVPNError.pairingRequired }
        let wireGuard = usesWireGuard
        UserDefaults.standard.enableEMPforWireguard = wireGuard
        if wireGuard { try await prepareWireGuard() }
        try await AppBootManager.shared.startMinimuxer(pairingFile: pairing)
        // Starting the server doesn't change the network interfaces, so look for the device again.
        await Minimuxer.shared.network.refreshEndpoint()
        try await ensureMinimuxerReady()
        try Task.checkCancellation()
        lastError = nil
    }

    /// Makes sure WireGuard has a working server to talk to. iOS can break the server's socket while
    /// SideDock is suspended, and it doesn't recover by itself, so a silent tunnel gets a new server.
    private func prepareWireGuard() async throws {
        if await Self.tunnelAnswers() { return }
        try? await stopEMProxy()
        try await startEMProxy()
        // WireGuard can take about 15 seconds to notice that the old server has gone.
        let deadline = Date.now.addingTimeInterval(15)
        while Date.now < deadline {
            if await Self.tunnelAnswers() { return }
            try await Task.sleep(for: .milliseconds(500))
        }
        // Carry on: the paired-device check that follows reports the real problem.
    }

    /// True when this iPhone replies through the tunnel. A refused connection is also a reply.
    private nonisolated static func tunnelAnswers() async -> Bool {
        await withTaskGroup(of: Bool.self) { group in
            for port in [NWEndpoint.Port(integerLiteral: 62078), NWEndpoint.Port(integerLiteral: 49152)] {
                group.addTask { await answers(on: port) }
            }
            for await answered in group where answered {
                group.cancelAll()
                return true
            }
            return false
        }
    }

    private nonisolated static func answers(on port: NWEndpoint.Port) async -> Bool {
        let connection = NWConnection(host: NWEndpoint.Host(devicePeer), port: port, using: .tcp)
        let states = AsyncStream<NWConnection.State> { continuation in
            connection.stateUpdateHandler = { continuation.yield($0) }
            continuation.onTermination = { _ in connection.cancel() }
            connection.start(queue: .global())
        }
        return await withTaskGroup(of: Bool.self) { group in
            group.addTask {
                for await state in states {
                    switch state {
                    case .ready: return true
                    case .waiting(.posix(.ECONNREFUSED)), .failed(.posix(.ECONNREFUSED)): return true
                    case .failed, .cancelled: return false
                    default: continue
                    }
                }
                return false
            }
            group.addTask {
                try? await Task.sleep(for: .seconds(1))
                return false
            }
            let answered = await group.next() ?? false
            group.cancelAll()
            return answered
        }
    }

    private func readable(_ error: Error) -> String {
        if let error = error as? LocalVPNError { return error.localizedDescription }
        return "SideDock couldn’t reach this iPhone. Connect to Wi-Fi, turn on the SideStore tunnel in WireGuard, check the pairing file, then try again. \(error.localizedDescription)"
    }
}

enum LocalVPNError: LocalizedError {
    case pairingRequired, inUse, externalNotConnected, connection(String)
    var errorDescription: String? {
        switch self {
        case .externalNotConnected: "Turn on the SideStore tunnel in WireGuard, then return to SideDock and try again. For a scheduled refresh, its local tunnel must already be connected."
        case .pairingRequired: "Import a pairing file for this iPhone in Settings → Connection & Pairing before using the local connection."
        case .inUse: "A SideDock operation is using the local connection. Wait for it to finish, then try again."
        case .connection(let message): message
        }
    }
}
