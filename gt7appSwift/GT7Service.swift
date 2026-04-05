import Foundation
import Network
import Observation

@Observable
final class GT7Service {
    var packet: GT7Packet?
    var isConnected = false
    var status = "Idle"
    var packetCount = 0

    @ObservationIgnored private var listener: NWListener?
    @ObservationIgnored private var heartbeatConnection: NWConnection?
    @ObservationIgnored private var heartbeatTimer: Timer?
    @ObservationIgnored private var incomingConnection: NWConnection?
    @ObservationIgnored private var targetIP = ""

    private static let sendPort: UInt16 = 33739
    private static let receivePort: UInt16 = 33740
    private static let salsa20Key: [UInt8] = Array(
        "Simulator Interface Packet GT7 ver 0.0".utf8.prefix(32)
    )

    // MARK: - Connect / Disconnect

    func connect(to ip: String) {
        targetIP = ip
        disconnect()

        do {
            let port = NWEndpoint.Port(rawValue: Self.receivePort)!
            listener = try NWListener(using: .udp, on: port)
        } catch {
            status = "Failed: \(error.localizedDescription)"
            return
        }

        listener?.newConnectionHandler = { [weak self] newConn in
            Task { @MainActor in
                self?.handleNewConnection(newConn)
            }
        }

        listener?.stateUpdateHandler = { [weak self] newState in
            Task { @MainActor in
                guard let self else { return }
                switch newState {
                case .ready:
                    self.status = "Listening... waiting for data"
                case .failed(let error):
                    self.status = "Error: \(error.localizedDescription)"
                default:
                    break
                }
            }
        }

        listener?.start(queue: .global(qos: .userInteractive))

        let conn = NWConnection(
            host: NWEndpoint.Host(targetIP),
            port: NWEndpoint.Port(rawValue: Self.sendPort)!,
            using: .udp
        )
        heartbeatConnection = conn
        conn.start(queue: .global())

        heartbeatTimer = Timer.scheduledTimer(
            withTimeInterval: 0.1, repeats: true
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.sendHeartbeat()
            }
        }

        isConnected = true
        status = "Connecting to \(ip)..."
    }

    func disconnect() {
        heartbeatTimer?.invalidate()
        heartbeatTimer = nil
        incomingConnection?.cancel()
        incomingConnection = nil
        heartbeatConnection?.cancel()
        heartbeatConnection = nil
        listener?.cancel()
        listener = nil
        isConnected = false
        packetCount = 0
        packet = nil
        status = "Idle"
    }

    // MARK: - Heartbeat

    private func sendHeartbeat() {
        heartbeatConnection?.send(
            content: Data("A".utf8),
            completion: .contentProcessed { _ in }
        )
    }

    // MARK: - Receive

    private func handleNewConnection(_ connection: NWConnection) {
        incomingConnection?.cancel()
        incomingConnection = connection
        connection.start(queue: .global(qos: .userInteractive))
        setupReceive(on: connection)
        status = "Receiving data from \(targetIP)"
    }

    private func setupReceive(on connection: NWConnection) {
        connection.receiveMessage { [weak self] data, _, _, error in
            Task { @MainActor in
                guard let self else { return }

                if let error {
                    self.status = "Error: \(error.localizedDescription)"
                    return
                }

                if let data {
                    self.processPacket(data)
                }

                self.setupReceive(on: connection)
            }
        }
    }

    // MARK: - Decrypt & Parse

    private func processPacket(_ data: Data) {
        let encrypted = [UInt8](data)
        guard let decrypted = Self.decryptPacket(encrypted) else { return }
        packet = GT7Packet(bytes: decrypted)
        packetCount += 1
    }

    private static func decryptPacket(_ encrypted: [UInt8]) -> [UInt8]? {
        guard encrypted.count >= 68 else { return nil }

        let iv1 = UInt32(encrypted[64]) |
                  UInt32(encrypted[65]) << 8 |
                  UInt32(encrypted[66]) << 16 |
                  UInt32(encrypted[67]) << 24
        let iv2 = iv1 ^ 0xDEADBEAF

        var nonce = [UInt8](repeating: 0, count: 8)
        nonce[0] = UInt8(truncatingIfNeeded: iv2)
        nonce[1] = UInt8(truncatingIfNeeded: iv2 >> 8)
        nonce[2] = UInt8(truncatingIfNeeded: iv2 >> 16)
        nonce[3] = UInt8(truncatingIfNeeded: iv2 >> 24)
        nonce[4] = UInt8(truncatingIfNeeded: iv1)
        nonce[5] = UInt8(truncatingIfNeeded: iv1 >> 8)
        nonce[6] = UInt8(truncatingIfNeeded: iv1 >> 16)
        nonce[7] = UInt8(truncatingIfNeeded: iv1 >> 24)

        let cipher = Salsa20(key: salsa20Key, nonce: nonce)
        let decrypted = cipher.process(encrypted)

        let magic = UInt32(decrypted[0]) |
                    UInt32(decrypted[1]) << 8 |
                    UInt32(decrypted[2]) << 16 |
                    UInt32(decrypted[3]) << 24

        guard magic == 0x47375330 else { return nil }
        return decrypted
    }
}
