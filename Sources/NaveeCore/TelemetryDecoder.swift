import Foundation

/// Read-only decoder for NAVEE telemetry payloads.
/// CONFIRMED reference: DTBleManager handleData:range: converts data to hex, skips first 6 hex chars (3-byte header), extracts hex-char range, converts hex to integer.
/// CONFIRMED field mapping: getBikeBleDataWithData @ 0x45f8.
/// Unverified fields return 0 / remain default.
public struct TelemetryDecoder {
    public init() {}

    public func decodeTelemetryResponse(_ data: Data) -> TelemetrySnapshot {
        let hex = data.map { String(format: "%02x", $0) }.joined()
        guard hex.count > NaveeProtocol.payloadHeaderHexCharsToSkip else {
            return .zero(source: "ble-parse-short")
        }
        let payloadHex = String(hex.dropFirst(NaveeProtocol.payloadHeaderHexCharsToSkip))

        func fieldInt(_ offset: Int, _ length: Int) -> Int? {
            let start = payloadHex.index(payloadHex.startIndex, offsetBy: offset, limitedBy: payloadHex.endIndex)
            guard let start else { return nil }
            let end = payloadHex.index(start, offsetBy: length, limitedBy: payloadHex.endIndex)
            guard let end else { return nil }
            let slice = String(payloadHex[start..<end])
            return Int(slice, radix: 16)
        }

        // CONFIRMED mappings from DTBleSDK getBikeBleDataWithData
        let battery = fieldInt(0x22, 2)
        let light = fieldInt(0x26, 2)
        let unit = fieldInt(0x28, 2)
        let lock = fieldInt(0x2a, 2)
        let range = fieldInt(0x2c, 2)

        // UNVERIFIED / discarded in decomp: 0x02,0x0a,0x12,0x1a,0x1e,0x24 - DO NOT map to odo/trip/speed/total.
        return TelemetrySnapshot(
            timestamp: Date(),
            speedKmh: 0,
            batteryPercent: battery ?? 0,
            rangeKm: range.map { Double($0) } ?? 0,
            odoKm: 0,
            tripKm: 0,
            totalMileageKm: 0,
            lockStatus: lock ?? 0,
            lightStatus: light ?? 0,
            unitRaw: unit ?? 0,
            source: "ble-dtble-cmd37"
        )
    }
}
