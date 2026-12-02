import SwiftUI
import NaveeCore

struct EverythingTabView: View {
    @ObservedObject var provider: MockTelemetryProvider
    #if canImport(CoreBluetooth)
    @ObservedObject var ble: ReadOnlyBLEClient
    #endif

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                metricsSection
                bleConnectionSection
                rawFramesSection
                safetySection
            }
            .padding(16)
        }
        .background(Color.black.ignoresSafeArea())
    }

    private var metricsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("ODOMETER / MILEAGE / TRIP")
                .font(.caption.weight(.semibold))
                .foregroundColor(.gray)
            Text("Values below are mock/unverified until confirmed by live BLE captures. NAVEE_REVERSE_ENGINEERING.txt marks odo/trip/total mileage offsets/scaling as UNCONFIRMED/UNKNOWN.")
                .font(.caption2)
                .foregroundColor(.orange)

            metricRow(title: "Odometer", value: formatted(provider.currentState.telemetry.odoKm), unit: "km", confidence: "UNCONFIRMED OFFSET/SCALING")
            metricRow(title: "Trip", value: formatted(provider.currentState.telemetry.tripKm), unit: "km", confidence: "UNCONFIRMED OFFSET/SCALING")
            metricRow(title: "Total Mileage", value: formatted(provider.currentState.telemetry.totalMileageKm), unit: "km", confidence: "UNCONFIRMED OFFSET/SCALING")
            metricRow(title: "Scooter Range", value: formatted(provider.currentState.telemetry.rangeKm), unit: "km", confidence: "DTBleSDK offset 0x2c (CONFIRMED field, live mapping pending)")
            metricRow(title: "Speed", value: formatted(provider.currentState.telemetry.speedKmh), unit: "km/h", confidence: "UNCONFIRMED live BLE offset")
        }
        .padding(14)
        .background(Color.white.opacity(0.06))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func metricRow(title: String, value: String, unit: String, confidence: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).foregroundColor(.white)
                Spacer()
                Text("\(value) \(unit)")
                    .foregroundColor(.cyan)
                    .font(.subheadline.monospacedDigit())
            }
            Text(confidence)
                .font(.caption2)
                .foregroundColor(.gray)
        }
        .padding(10)
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var bleConnectionSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("BLE CONNECTION (READ-ONLY)")
                .font(.caption.weight(.semibold))
                .foregroundColor(.gray)

            #if canImport(CoreBluetooth)
            kv("State", ble.state.rawValue, valueColor: ble.state == .connectedReadOnly ? .green : .orange)
            kv("Disconnect / timeout", ble.lastDisconnectReason.isEmpty ? "--" : ble.lastDisconnectReason)
            kv("Unauth window", "~3-4.5s (disconnect expected if unauthenticated)")
            kv("Battery Service 180F / 2A19", ble.batteryServicePercent.map { "\($0)%" } ?? "--", valueColor: .green)
            kv("Last telemetry source", provider.currentState.telemetry.source)

            HStack(spacing: 10) {
                Button(ble.state == .scanning ? "Scanning..." : "Scan / Connect NAVEE") { ble.startScan() }
                    .buttonStyle(.borderedProminent)
                    .tint(.cyan)
                    .disabled(ble.state == .scanning || ble.state == .connecting || ble.state == .discovering)
                Button("Disconnect") { ble.disconnect() }
                    .buttonStyle(.bordered)
                    .tint(.gray)
            }
            Text("Scans for \"NAVEE\" or mfg prefix 6C 01. Discovers D0FF+180F, reads B001/2A19, subscribes B003/2A19 immediately. No writes.")
                .font(.caption2)
                .foregroundColor(.gray)
            #else
            Text("CoreBluetooth unavailable on this platform.")
                .foregroundColor(.gray)
            #endif
        }
        .padding(14)
        .background(Color.white.opacity(0.06))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var rawFramesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("LIVE RAW HEX (READ-ONLY)")
                .font(.caption.weight(.semibold))
                .foregroundColor(.gray)
            #if canImport(CoreBluetooth)
            rawBlock(title: "B001 (0000B001-3C17-D293-8E48-14FE2E4DA212) Read", value: ble.lastB001Hex)
            rawBlock(title: "B003 (0000B003-3C17-D293-8E48-14FE2E4DA212) Notify", value: ble.lastB003Hex)
            rawBlock(title: "Battery 2A19 (00002A19-...)", value: ble.batteryServicePercent.map { String(format: "%02X", $0) } ?? "--")
            #else
            Text("No BLE data on this platform.")
                .foregroundColor(.gray)
            #endif
        }
        .padding(14)
        .background(Color.white.opacity(0.06))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func rawBlock(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundColor(.gray)
            Text(value)
                .font(.caption.monospaced())
                .foregroundColor(.white)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
                .background(Color.white.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }

    private var safetySection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("SAFETY / SCOPE")
                .font(.caption.weight(.semibold))
                .foregroundColor(.gray)
            Text("Strict read-only: no writeValue calls, B002 never written. No lock/light/mode/unit commands. No MPH/KMH toggle. Unconfirmed offsets/scaling are labeled, not faked.")
                .font(.caption2)
                .foregroundColor(.gray)
        }
        .padding(14)
        .background(Color.white.opacity(0.06))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func kv(_ key: String, _ value: String, valueColor: Color = .white) -> some View {
        HStack(alignment: .top) {
            Text(key).foregroundColor(.gray).font(.caption)
            Spacer()
            Text(value).foregroundColor(valueColor).font(.caption.monospacedDigit()).multilineTextAlignment(.trailing)
        }
    }

    private func formatted(_ value: Double?) -> String {
        guard let value else { return "--" }
        return String(format: "%.1f", value)
    }
}
