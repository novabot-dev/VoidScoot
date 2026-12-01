import Foundation

/// Protocol constants derived from static reverse engineering.
/// Source: NAVEE_REVERSE_ENGINEERING.txt / DTBleSDK decompilation.
/// Every field is labeled by confidence. UNKNOWN values are intentionally nil/absent.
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
        case control = "32"       // CONFIRMED: controlLockCMD/controlLightCMD/modifyUnitCMD
        case telemetry = "37"     // CONFIRMED: getBikeBleDataCMD (data "01")

        public var confidence: Confidence { .confirmed }
    }

    /// CONFIRMED: getBikeBleDataCMD sends cmd "37" with data "01".
    public static let telemetryQueryDataHex = "01"

    /// CONFIRMED: handleData:range: skips first 6 hex chars (3-byte header) before extracting payload fields.
    public static let payloadHeaderHexCharsToSkip = 6

    /// CONFIRMED telemetry payload field offsets (hex-char offsets within payload after 3-byte header skip).
    /// Source: DTBleManager getBikeBleDataWithData: @ 0x45f8.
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

    /// UNKNOWN: GATT service/characteristic UUIDs not extracted yet.
    /// DTBleManager has notifyService/notifyCharacteristic/writeService/writeCharacteristic selectors.
    /// Cfstrings near advertisement parsing include ffe0/ffe4/ffe5/ffe9 and 2739/27391 - DO NOT TREAT AS CONFIRMED UUIDS.
    public static let gattServiceUUIDs: [String] = []
    public static let gattCharacteristicUUIDs: [String] = []

    /// UNKNOWN: checksum algorithm (NSString(DT) validateHex:) not reversed.
    public static let checksumAlgorithm: String? = nil
}
