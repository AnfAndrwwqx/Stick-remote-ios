import Foundation
import Darwin

/// Magic Packet для включения ТВ по wifiMac. Ошибки отправки игнорируются:
/// без multicast-entitlement широковещательная доставка может не сработать.
enum WakeOnLAN {
    static func parseMAC(_ value: String) -> [UInt8]? {
        let normalized = value.replacingOccurrences(of: "-", with: ":")
        let parts = normalized.split(separator: ":").map { $0.trimmingCharacters(in: .whitespaces) }
        guard parts.count == 6 else { return nil }
        var bytes: [UInt8] = []
        for part in parts {
            guard part.count == 2, let byte = UInt8(part, radix: 16) else { return nil }
            bytes.append(byte)
        }
        return bytes
    }

    static func buildPacket(mac: [UInt8]) -> [UInt8] {
        guard mac.count == 6 else { return [] }
        var packet = [UInt8](repeating: 0xFF, count: 6)
        for _ in 0..<16 {
            packet.append(contentsOf: mac)
        }
        return packet
    }

    static func send(mac: String, ip: String) {
        guard let macBytes = parseMAC(mac) else { return }
        let packet = buildPacket(mac: macBytes)
        let broadcast = subnetBroadcast(for: ip)
        DispatchQueue.global(qos: .utility).async {
            sendPacket(packet, to: ip)
            if let broadcast = broadcast {
                sendPacket(packet, to: broadcast)
            }
            sendPacket(packet, to: "255.255.255.255")
        }
    }

    static func subnetBroadcast(for ip: String) -> String? {
        var address = sockaddr_in()
        guard ip.withCString({ inet_pton(AF_INET, $0, &address.sin_addr) == 1 }) else { return nil }
        let network = UInt32(bigEndian: address.sin_addr.s_addr) & 0xFFFFFF00
        var inAddr = in_addr(s_addr: UInt32(bigEndian: network | 0xFF))
        var buffer = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
        return withUnsafePointer(to: &inAddr) { pointer in
            pointer.withMemoryRebound(to: in_addr.self, capacity: 1) { inAddrPtr in
                inet_ntop(AF_INET, inAddrPtr, &buffer, socklen_t(INET_ADDRSTRLEN))
                    .map { String(cString: $0) }
            }
        }
    }

    private static func sendPacket(_ packet: [UInt8], to host: String) {
        let fd = socket(AF_INET, SOCK_DGRAM, 0)
        guard fd >= 0 else { return }
        defer { close(fd) }

        var enabled: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_BROADCAST, &enabled, socklen_t(MemoryLayout<Int32>.size))

        var address = sockaddr_in()
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = UInt16(9).bigEndian
        guard host.withCString({ inet_pton(AF_INET, $0, &address.sin_addr) == 1 }) else { return }

        _ = packet.withUnsafeBytes { buffer in
            withUnsafePointer(to: &address) { pointer in
                pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockaddrPointer in
                    sendto(
                        fd,
                        buffer.baseAddress,
                        buffer.count,
                        0,
                        sockaddrPointer,
                        socklen_t(MemoryLayout<sockaddr_in>.size)
                    )
                }
            }
        }
    }
}
