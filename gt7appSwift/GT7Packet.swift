import Foundation

struct GT7Packet {
    // Physics
    let positionX: Float
    let positionY: Float
    let positionZ: Float
    let velocityX: Float
    let rotationPitch: Float
    let rotationYaw: Float
    let rotationRoll: Float

    // Suspension & Tyres
    let rideHeight: Float
    let tyreTempFL: Float
    let tyreTempFR: Float
    let tyreTempRL: Float
    let tyreTempRR: Float

    // Engine & Vehicle
    let rpm: Float
    let carSpeed: Float
    let rpmRevWarning: UInt16
    let rpmRevLimiter: UInt16
    let estimatedTopSpeed: Int16
    let carId: Int32

    // Fluid & Temperature
    let currentFuel: Float
    let fuelCapacity: Float
    let boost: Float
    let oilPressure: Float
    let waterTemp: Float
    let oilTemp: Float

    // Timing & Race
    let packageId: Int32
    let currentLap: Int16
    let totalLaps: Int16
    let bestLap: Int32
    let lastLap: Int32
    let timeOnTrack: Int32
    let currentPosition: Int16
    let totalPositions: Int16

    // Input
    let throttle: UInt8
    let brake: UInt8
    let clutch: Float

    // Flags & Gear
    let simulatorFlags: UInt16
    let currentGear: UInt8
    let suggestedGear: UInt8

    // MARK: - Computed

    var speedKph: Float { carSpeed * 3.6 }
    var boostKpa: Float { (boost - 1.0) * 100.0 }
    var throttleNormalized: Float { Float(throttle) / 255.0 }
    var brakeNormalized: Float { Float(brake) / 255.0 }
    var fuelRatio: Float { fuelCapacity > 0 ? currentFuel / fuelCapacity : 0 }

    var isOnTrack: Bool { simulatorFlags & (1 << 0) != 0 }
    var isPaused: Bool { simulatorFlags & (1 << 1) != 0 }
    var hasTurbo: Bool { simulatorFlags & (1 << 4) != 0 }
    var isRevLimitAlert: Bool { simulatorFlags & (1 << 5) != 0 }

    var gearText: String {
        currentGear == 0 ? "N" : "\(currentGear)"
    }

    static func formatLapTime(_ ms: Int32) -> String {
        if ms < 0 { return "--:--.---" }
        let total = Int(ms)
        let minutes = total / 60000
        let seconds = (total % 60000) / 1000
        let millis = total % 1000
        return String(format: "%d:%02d.%03d", minutes, seconds, millis)
    }

    // MARK: - Init from raw bytes

    init(bytes: [UInt8]) {
        positionX      = Self.float(bytes, 0x04)
        positionY      = Self.float(bytes, 0x08)
        positionZ      = Self.float(bytes, 0x0C)
        velocityX      = Self.float(bytes, 0x10)
        rotationPitch  = Self.float(bytes, 0x1C)
        rotationYaw    = Self.float(bytes, 0x20)
        rotationRoll   = Self.float(bytes, 0x24)

        rideHeight     = Self.float(bytes, 0x38)
        tyreTempFL     = Self.float(bytes, 0x60)
        tyreTempFR     = Self.float(bytes, 0x64)
        tyreTempRL     = Self.float(bytes, 0x68)
        tyreTempRR     = Self.float(bytes, 0x6C)

        rpm            = Self.float(bytes, 0x3C)
        carSpeed       = Self.float(bytes, 0x4C)
        rpmRevWarning  = Self.uint16(bytes, 0x88)
        rpmRevLimiter  = Self.uint16(bytes, 0x8A)
        estimatedTopSpeed = Self.int16(bytes, 0x8C)
        carId          = Self.int32(bytes, 0x124)

        currentFuel    = Self.float(bytes, 0x44)
        fuelCapacity   = Self.float(bytes, 0x48)
        boost          = Self.float(bytes, 0x50)
        oilPressure    = Self.float(bytes, 0x54)
        waterTemp      = Self.float(bytes, 0x58)
        oilTemp        = Self.float(bytes, 0x5C)

        packageId      = Self.int32(bytes, 0x70)
        currentLap     = Self.int16(bytes, 0x74)
        totalLaps      = Self.int16(bytes, 0x76)
        bestLap        = Self.int32(bytes, 0x78)
        lastLap        = Self.int32(bytes, 0x7C)
        timeOnTrack    = Self.int32(bytes, 0x80)
        currentPosition = Self.int16(bytes, 0x84)
        totalPositions = Self.int16(bytes, 0x86)

        throttle       = Self.byte(bytes, 0x91)
        brake          = Self.byte(bytes, 0x92)
        clutch         = Self.float(bytes, 0xF4)

        simulatorFlags = Self.uint16(bytes, 0x8E)

        let gearsRaw   = Self.byte(bytes, 0x90)
        currentGear    = gearsRaw & 0x0F
        suggestedGear  = gearsRaw >> 4
    }

    // MARK: - Byte readers (little-endian)

    private static func float(_ b: [UInt8], _ o: Int) -> Float {
        guard b.count >= o + 4 else { return 0 }
        let bits = UInt32(b[o]) | UInt32(b[o+1]) << 8 |
                   UInt32(b[o+2]) << 16 | UInt32(b[o+3]) << 24
        return Float(bitPattern: bits)
    }

    private static func uint16(_ b: [UInt8], _ o: Int) -> UInt16 {
        guard b.count >= o + 2 else { return 0 }
        return UInt16(b[o]) | UInt16(b[o+1]) << 8
    }

    private static func int16(_ b: [UInt8], _ o: Int) -> Int16 {
        Int16(bitPattern: uint16(b, o))
    }

    private static func int32(_ b: [UInt8], _ o: Int) -> Int32 {
        guard b.count >= o + 4 else { return 0 }
        let bits = UInt32(b[o]) | UInt32(b[o+1]) << 8 |
                   UInt32(b[o+2]) << 16 | UInt32(b[o+3]) << 24
        return Int32(bitPattern: bits)
    }

    private static func byte(_ b: [UInt8], _ o: Int) -> UInt8 {
        guard b.count > o else { return 0 }
        return b[o]
    }
}
