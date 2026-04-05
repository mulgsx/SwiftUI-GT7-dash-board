import Foundation

struct Salsa20 {
    private let key: [UInt8]
    private let nonce: [UInt8]

    init(key: [UInt8], nonce: [UInt8]) {
        precondition(key.count == 32, "Key must be 32 bytes")
        precondition(nonce.count == 8, "Nonce must be 8 bytes")
        self.key = key
        self.nonce = nonce
    }

    func process(_ data: [UInt8]) -> [UInt8] {
        var result = [UInt8](repeating: 0, count: data.count)
        var counter: UInt64 = 0
        var offset = 0

        while offset < data.count {
            let block = generateBlock(counter: counter)
            let remaining = min(64, data.count - offset)
            for i in 0..<remaining {
                result[offset + i] = data[offset + i] ^ block[i]
            }
            offset += 64
            counter += 1
        }

        return result
    }

    private func generateBlock(counter: UInt64) -> [UInt8] {
        var state: [UInt32] = [
            0x61707865,
            le32(key, 0),  le32(key, 4),  le32(key, 8),
            le32(key, 12),
            0x3320646e,
            le32(nonce, 0), le32(nonce, 4),
            UInt32(truncatingIfNeeded: counter),
            UInt32(truncatingIfNeeded: counter >> 32),
            0x79622d32,
            le32(key, 16), le32(key, 20), le32(key, 24),
            le32(key, 28),
            0x6b206574
        ]

        let original = state

        for _ in 0..<10 {
            qr(&state, 0, 4, 8, 12)
            qr(&state, 5, 9, 13, 1)
            qr(&state, 10, 14, 2, 6)
            qr(&state, 15, 3, 7, 11)
            qr(&state, 0, 1, 2, 3)
            qr(&state, 5, 6, 7, 4)
            qr(&state, 10, 11, 8, 9)
            qr(&state, 15, 12, 13, 14)
        }

        var block = [UInt8](repeating: 0, count: 64)
        for i in 0..<16 {
            let v = state[i] &+ original[i]
            block[i * 4]     = UInt8(truncatingIfNeeded: v)
            block[i * 4 + 1] = UInt8(truncatingIfNeeded: v >> 8)
            block[i * 4 + 2] = UInt8(truncatingIfNeeded: v >> 16)
            block[i * 4 + 3] = UInt8(truncatingIfNeeded: v >> 24)
        }
        return block
    }

    private func qr(_ s: inout [UInt32], _ a: Int, _ b: Int, _ c: Int, _ d: Int) {
        s[b] ^= rotl(s[a] &+ s[d], 7)
        s[c] ^= rotl(s[b] &+ s[a], 9)
        s[d] ^= rotl(s[c] &+ s[b], 13)
        s[a] ^= rotl(s[d] &+ s[c], 18)
    }

    private func rotl(_ v: UInt32, _ n: Int) -> UInt32 {
        (v << n) | (v >> (32 - n))
    }

    private func le32(_ bytes: [UInt8], _ i: Int) -> UInt32 {
        UInt32(bytes[i]) |
        UInt32(bytes[i + 1]) << 8 |
        UInt32(bytes[i + 2]) << 16 |
        UInt32(bytes[i + 3]) << 24
    }
}
