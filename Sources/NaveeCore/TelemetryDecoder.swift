import Foundation

/// Capture-driven decoder for NAVEE 55AA00 BLE frames (btsnoop 2026-12-02).
/// CONFIRMED: frames start with 55 AA 00; notifications on B003 carry cmd 0x90/0x92 telemetry.
/// Battery correlation: 9013 byte8 and 9214 byte5 match (0x5D=93 in capture) -> battery %.
/// Other fields are CAPTURE-DERIVED HYPOTHESES; unverified remain 0.
public struct TelemetryDecoder {
    public init() {}

    public func decodeTelemetryResponse(_ data: Data) -> TelemetrySnapshot {
        let bytes = [UInt8](data)
        guard bytes.count >= 5 else { return .zero(source: "ble-short") }
        // 55 AA 00 protocol
        if bytes.count >= 3, bytes[0] == 0x55, bytes[1] == 0xAA, bytes[2] == 0x00 {
            let cmd = bytes.count > 4 ? bytes[3] : 0
            let sub = bytes.count > 4 ? bytes[4] : 0
            if cmd == 0x90 && sub == 0x13 && bytes.count >= 23 {
                // Capture-derived 9013 telemetry
                let battery = Int(bytes[8]) // CONFIRMED correlation with 9214
                let speedRaw = Int(bytes[18]) | (Int(bytes[19]) << 8) // LE, hypothesis: 0.01 km/h
                let odoRaw = Int(bytes[14]) | (Int(bytes[15]) << 8) | (Int(bytes[16]) << 16) | (Int(bytes[17]) << 24) // LE 32-bit, hypothesis: 0.01 km
                let speed = Double(speedRaw) / 100.0
                let odo = Double(odoRaw) / 100.0
                return TelemetrySnapshot(
                    timestamp: Date(),
                    speedKmh: speed, // CAPTURE-DERIVED hypothesis
                    batteryPercent: battery,
                    rangeKm: nil,
                    odoKm: odo,
                    tripKm: nil,
                    totalMileageKm: nil,
                    lockStatus: 0, lightStatus: 0, unitRaw: 0,
                    source: "ble-55aa-9013"
                )
            }
            if cmd == 0x92 && sub == 0x14 && bytes.count >= 22 {
                let battery = Int(bytes[5]) // CONFIRMED correlation
                let odoRaw = Int(bytes[20]) | (Int(bytes[21]) << 8) // LE 16-bit, hypothesis: 0.1 km
                return TelemetrySnapshot(
                    timestamp: Date(),
                    speedKmh: 0,
                    batteryPercent: battery,
                    rangeKm: 0,
                    odoKm: Double(odoRaw) / 10.0, // CAPTURE-DERIVED hypothesis
                    tripKm: 0,
                    totalMileageKm: 0,
                    lockStatus: 0, lightStatus: 0, unitRaw: 0,
                    source: "ble-55aa-9214"
                )
            }
            return .zero(source: "ble-55aa-unknown")
        }

        // Fallback: legacy DTBleSDK 55 frame (kept for reference)
        let hex = data.map { String(format: "%02x", $0) }.joined()
        guard hex.count > NaveeProtocol.payloadHeaderHexCharsToSkip else { return .zero(source: "ble-parse-short") }
        let payloadHex = String(hex.dropFirst(NaveeProtocol.payloadHeaderHexCharsToSkip))
        func fieldInt(_ offset: Int, _ length: Int) -> Int? {
            let start = payloadHex.index(payloadHex.startIndex, offsetBy: offset, limitedBy: payloadHex.endIndex)
            guard let start else { return nil }
            let end = payloadHex.index(start, offsetBy: length, limitedBy: payloadHex.endIndex)
            guard let end else { return nil }
            return Int(String(payloadHex[start..<end]), radix: 16)
        }
        let battery = fieldInt(0x22, 2)
        let light = fieldInt(0x26, 2)
        let unit = fieldInt(0x28, 2)
        let lock = fieldInt(0x2a, 2)
        let range = fieldInt(0x2c, 2)
        return TelemetrySnapshot(timestamp: Date(), speedKmh: 0, batteryPercent: battery ?? 0, rangeKm: range.map { Double($0) } ?? 0, odoKm: 0, tripKm: 0, totalMileageKm: 0, lockStatus: lock ?? 0, lightStatus: light ?? 0, unitRaw: unit ?? 0, source: "ble-dtble-cmd37")
    }
}
