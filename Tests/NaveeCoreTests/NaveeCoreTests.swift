import XCTest
@testable import NaveeCore

final class NaveeCoreTests: XCTestCase {
    func testRangeEstimatorUsesAllModes() {
        let telemetry = TelemetrySnapshot(batteryPercent: 80, rangeKm: 20, source: "test")
        let estimates = RangeEstimator().estimate(telemetry: telemetry, weather: WeatherInput(temperatureC: 20, windKph: 5, condition: .clear))
        XCTAssertEqual(estimates.count, 3)
        XCTAssertEqual(Set(estimates.map(\.mode)), Set(RideMode.allCases))
    }

    func testWeatherPenalizesColdAndWind() {
        let telemetry = TelemetrySnapshot(batteryPercent: 100, rangeKm: 30, source: "test")
        let warm = RangeEstimator().estimate(telemetry: telemetry, weather: WeatherInput(temperatureC: 22, windKph: 0, condition: .clear))
        let coldWindy = RangeEstimator().estimate(telemetry: telemetry, weather: WeatherInput(temperatureC: -5, windKph: 40, condition: .snow))
        let warmStd = warm.first(where: { $0.mode == .standard })!.estimatedKm
        let coldStd = coldWindy.first(where: { $0.mode == .standard })!.estimatedKm
        XCTAssertLessThan(coldStd, warmStd)
    }

    func testDecoderReadsConfirmedTelemetryFields() {
        // handleData:range skips first 6 hex chars (3 bytes header), then reads hex-char offset/length.
        // Build payloadHex so that offsets 0x22,0x26,0x28,0x2a,0x2c contain known values.
        var payload = Array(repeating: Character("0"), count: 0x40)
        func set(_ offset: Int, _ hex: String) {
            let chars = Array(hex)
            for (i, c) in chars.enumerated() { payload[offset + i] = c }
        }
        set(0x22, "50") // battery 0x50 = 80
        set(0x26, "01") // light
        set(0x28, "00") // unit
        set(0x2a, "01") // lock
        set(0x2c, "19") // range 0x19 = 25

        let payloadHex = String(payload)
        let fullHex = "aabbcc" + payloadHex // 3-byte header + payload
        let data = Data(hexString: fullHex)!
        let snap = TelemetryDecoder().decodeTelemetryResponse(data)
        XCTAssertEqual(snap.batteryPercent, 80)
        XCTAssertEqual(snap.lightStatus, 1)
        XCTAssertEqual(snap.unitRaw, 0)
        XCTAssertEqual(snap.lockStatus, 1)
        XCTAssertEqual(snap.rangeKm, 25)
    }

    func testMockProviderProducesReadOnlyState() {
        let provider = MockTelemetryProvider()
        provider.start()
        let state = provider.currentState
        XCTAssertEqual(state.telemetry.batteryPercent, 0)
        XCTAssertEqual(state.telemetry.speedKmh, 0)
        XCTAssertEqual(state.estimates.count, 3)
        provider.stop()
    }

    func testNaveeAuthValidateHexAndFrame() {
        // validateHex: XOR all bytes, then ~xor, hex even length
        let bytes = Data([0x55, 0x02, 0x01, 0x00])
        let chk = NaveeAuth.validateHex(bytes)
        var xor: UInt8 = 0
        for b in bytes { xor ^= b }
        let expected = NaveeAuth.getHexByDecimal(Int(~xor))
        XCTAssertEqual(chk, expected)

        let frame = NaveeAuth.buildFrame(cmd: "37", dataHex: "01")
        XCTAssertNotNil(frame)
        XCTAssertEqual(frame?.first, 0x55)
        // checksum should validate: last byte(s) correspond to validateHex of prefix
        if let frame {
            let prefix = frame.dropLast((NaveeAuth.validateHex(frame.dropLast(0)) .count)/2) // not reliable; compute directly
            let prefixLen = frame.count - 1 // checksum is 1 byte -> 2 hex chars usually
            let prefixData = frame.prefix(prefixLen)
            let chk2 = NaveeAuth.validateHex(Data(prefixData))
            let fullHex = prefixData.map { String(format: "%02x", $0) }.joined() + chk2.lowercased()
            let rebuilt = Data(hexString: fullHex)
            XCTAssertEqual(rebuilt, frame)
        }
    }
}

private extension Data {
    init?(hexString: String) {
        let clean = hexString.filter { !$0.isWhitespace }
        guard clean.count % 2 == 0 else { return nil }
        var data = Data()
        var idx = clean.startIndex
        while idx < clean.endIndex {
            let next = clean.index(idx, offsetBy: 2)
            guard let b = UInt8(clean[idx..<next], radix: 16) else { return nil }
            data.append(b)
            idx = next
        }
        self = data
    }
}
