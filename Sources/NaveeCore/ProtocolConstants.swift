import Foundation

/// Protocol constants derived from static reverse engineering and confirmed hardware observations.
/// Every field is labeled by confidence. UNKNOWN values are intentionally nil/absent.
/// DO NOT add write/control commands - VoidScoot is strict read-only.
public enum NaveeProtocol {
    public enum Confidence: String, Codable {
        case confirmed
        case hypothesis
        case unknown
    }

    /// CONFIRMED: outbound frame starts with 0x55 and uses hex-encoded CMD/LEN/DATA/CHECKSUM.
    /// CONFIRMED: DTBluetoothTool cmdString:data: builds "55" + cmd + lenHex + data + checksumHex.
    public static let framePrefix: UInt8 = 0x55

    /// CONFIRMED command IDs (hex strings in DTBleSDK).
    public enum Command: String, CaseIterable, Codable {
        case auth = "02"          // CONFIRMED: authenticationCMD
        case timeSync = "06"      // CONFIRMED: uploadTimeCMD
        case control = "32"       // CONFIRMED: controlLockCMD/controlLightCMD/modifyUnitCMD - DO NOT USE (read-only app)
        case telemetry = "37"     // CONFIRMED: getBikeBleDataCMD (data "01")

        public var confidence: Confidence { .confirmed }
    }

    /// CONFIRMED: getBikeBleDataCMD sends cmd "37" with data "01".
    public static let telemetryQueryDataHex = "01"

    /// CONFIRMED: handleData:range: skips first 6 hex chars (3-byte header) before extracting payload fields.
    public static let payloadHeaderHexCharsToSkip = 6

    // MARK: - CONFIRMED ON HARDWARE (BLE Advertisement / GATT)

    /// CONFIRMED (hardware): Advertised local name.
    public static let advertisedLocalName = "NAVEE"

    /// CONFIRMED (hardware): Manufacturer data bytes observed in advertisement.
    /// 6C 01 = company/prefix bytes; 5E EB 4A 82 47 AE 04 = 7 payload bytes.
    public static let manufacturerDataHex = "6C015EEB4A8247AE04"
    public static let manufacturerDataPrefix: [UInt8] = [0x6C, 0x01]

    /// CONFIRMED (hardware): Primary Vendor Service UUID.
    public static let vendorServiceUUID = "0000D0FF-3C17-D293-8E48-14FE2E4DA212"

    /// CONFIRMED (hardware): B001 - Read.
    public static let b001ReadUUID = "0000B001-3C17-D293-8E48-14FE2E4DA212"
    /// CONFIRMED (hardware): B002 - Write, Write Without Response. Allowed ONLY for capture-observed 55AA00 init/heartbeat (3009, 6F05, 55AA00) to keep session alive. NO control cmds.
    public static let b002WriteUUID_DO_NOT_WRITE = "0000B002-3C17-D293-8E48-14FE2E4DA212"
    /// CONFIRMED (hardware): B003 - Notify (CCCD 0x2902).
    public static let b003NotifyUUID = "0000B003-3C17-D293-8E48-14FE2E4DA212"

    /// CONFIRMED (hardware): Standard Battery Service.
    public static let batteryServiceUUID = "0000180F-0000-1000-8000-00805F9B34FB"
    /// CONFIRMED (hardware): Battery Level characteristic - Read, Notify (CCCD 0x2902).
    public static let batteryLevelUUID = "00002A19-0000-1000-8000-00805F9B34FB"

    /// CONFIRMED (hardware): Unauthenticated connections remain open ~4.5s before peripheral disconnects.
    /// Read B001/2A19 and subscribe B003/2A19 immediately on characteristic discovery.
    public static let unauthenticatedDisconnectSeconds: Double = 4.5

    public static let gattServiceUUIDs: [String] = [vendorServiceUUID, batteryServiceUUID]
    public static let gattCharacteristicUUIDs: [String] = [b001ReadUUID, b002WriteUUID_DO_NOT_WRITE, b003NotifyUUID, batteryLevelUUID]

    // MARK: - Telemetry field mapping (DTBleSDK decomp - CONFIRMED offsets, mapping confidence as noted)

    public struct TelemetryField {
        public let name: String
        public let hexCharOffset: Int
        public let hexCharLength: Int
        public let confidence: Confidence
        public let note: String

        public init(name: String, hexCharOffset: Int, hexCharLength: Int, confidence: Confidence, note: String) {
            self.name = name
            self.hexCharOffset = hexCharOffset
            self.hexCharLength = hexCharLength
            self.confidence = confidence
            self.note = note
        }
    }

    public static let telemetryFields: [TelemetryField] = [
        .init(name: "unknown_02", hexCharOffset: 0x02, hexCharLength: 8, confidence: .hypothesis, note: "Read but discarded in decomp; hypothesis: odometer/total. VERIFY."),
        .init(name: "unknown_0a", hexCharOffset: 0x0a, hexCharLength: 8, confidence: .hypothesis, note: "Read but discarded in decomp; hypothesis: trip. VERIFY."),
        .init(name: "unknown_12", hexCharOffset: 0x12, hexCharLength: 8, confidence: .hypothesis, note: "Read but discarded in decomp. VERIFY."),
        .init(name: "unknown_1a", hexCharOffset: 0x1a, hexCharLength: 4, confidence: .unknown, note: "Read but discarded in decomp. VERIFY."),
        .init(name: "unknown_1e", hexCharOffset: 0x1e, hexCharLength: 4, confidence: .unknown, note: "Read but discarded in decomp. VERIFY."),
        .init(name: "battery",    hexCharOffset: 0x22, hexCharLength: 2, confidence: .confirmed, note: "Mapped to DTBikeBleData.battery by decomp."),
        .init(name: "unknown_24", hexCharOffset: 0x24, hexCharLength: 2, confidence: .unknown, note: "Read but discarded in decomp. VERIFY."),
        .init(name: "lightStatus",hexCharOffset: 0x26, hexCharLength: 2, confidence: .confirmed, note: "Mapped to DTBikeBleData.lightStatus."),
        .init(name: "unit",       hexCharOffset: 0x28, hexCharLength: 2, confidence: .confirmed, note: "Mapped to DTBikeBleData.unit."),
        .init(name: "lockStatus", hexCharOffset: 0x2a, hexCharLength: 2, confidence: .confirmed, note: "Mapped to DTBikeBleData.lockStatus."),
        .init(name: "range",      hexCharOffset: 0x2c, hexCharLength: 2, confidence: .confirmed, note: "Mapped to DTBikeBleData.range."),
    ]

    /// CONFIRMED (2026-12-02): validateHex XORs all frame bytes, returns getHexByDecimal((~xor)&0xFF).
    public static let checksumAlgorithm: String? = "xor-not-getHexByDecimal"
}
