import Foundation

/// Read-only decoder for NAVEE telemetry payloads.
/// CONFIRMED behavior reference: DTBleManager handleData:range: converts data to hex,
/// skips first 6 hex chars (3-byte header), extracts hex-char range, converts hex to integer.
/// CONFIRMED field mapping reference: getBikeBleDataWithData: @ 0x45f8 in DTBleSDK.
public struct TelemetryDecoder {
    public init() {}

    public func decodeTelemetryResponse(_ data: Data) -> TelemetrySnapshot {
        let hex = data.map { String(format: "%02x", $0) }.joined()
        let payloadHex = String(hex.dropFirst(NaveeProtocol.payloadHeaderHexCharsToSkip))

        func fieldInt(_ offset: Int, _ length: Int) -> Int? {
            let start = payloadHex.index(payloadHex.startIndex, offsetBy: offset, limitedBy: payloadHex.endIndex)
            guard let start else { return nil }
            let end = payloadHex.index(start, offsetBy: length, limitedBy: payloadHex.endIndex)
            guard let end else { return nil }
            let slice = String(payloadHex[start..<end])
            return Int(slice, radix: 16)
        }

        // CONFIRMED mappings
        let battery = fieldInt(0x22, 2)
        let light = fieldInt(0x26, 2)
        let unit = fieldInt(0x28, 2)
        let lock = fieldInt(0x2a, 2)
        let range = fieldInt(0x2c, 2)

        // HYPOTHESIS/UNKNOWN: discarded fields in decompilation. Parsed for visibility only, NOT trusted.
        let unknown02 = fieldInt(0x02, 8)
        let unknown0a = fieldInt(0x0a, 8)
        let unknown12 = fieldInt(0x12, 8)

        // We do not guess scaling/units for unknown fields. Leave odo/trip/total nil unless confirmed source provides them.
        return TelemetrySnapshot(
            timestamp: Date(),
            speedKmh: nil,
            batteryPercent: battery,
            rangeKm: range.map { Double($0) },
            odoKm: nil,
            tripKm: nil,
            totalMileageKm: nil,
            lockStatus: lock,
            lightStatus: light,
            unitRaw: unit,
            source: "ble-decoder-hypothesis-aware"
        )
        // NOTE: unknown02/0a/12 are intentionally not mapped to odo/trip/speed because decomp showed them discarded.
        // Verify on real captures before mapping. See NAVEE_REVERSE_ENGINEERING.txt.
        _ = (unknown02, unknown0a, unknown12) // keep placeholders visible for future verified mapping
    }
}
