import SwiftUI
import NaveeCore

struct EverythingTabView: View {
    @ObservedObject var provider: MockTelemetryProvider
    #if canImport(CoreBluetooth)
    @ObservedObject var ble: ReadOnlyBLEClient
    #endif

    private var telemetry: TelemetrySnapshot {
        #if canImport(CoreBluetooth)
        if ble.state == .connectedReadOnly { return ble.lastTelemetry }
        #endif
        return provider.currentState.telemetry
    }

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
            Text("ODOMETER / MILEAGE / TRIP").font(.caption.weight(.semibold)).foregroundColor(.gray)
            Text("Unverified offsets/scaling stay at 0 until confirmed by live captures (NAVEE_REVERSE_ENGINEERING.txt).")
                .font(.caption2).foregroundColor(.orange)
            metricRow(title: "Odometer", value: formatted(telemetry.odoKm), unit: "km", confidence: "UNCONFIRMED OFFSET/SCALING - defaults 0")
            metricRow(title: "Trip", value: formatted(telemetry.tripKm), unit: "km", confidence: "UNCONFIRMED OFFSET/SCALING - defaults 0")
            metricRow(title: "Total Mileage", value: formatted(telemetry.totalMileageKm), unit: "km", confidence: "UNCONFIRMED OFFSET/SCALING - defaults 0")
            metricRow(title: "Scooter Range", value: formatted(telemetry.rangeKm), unit: "km", confidence: "DTBleSDK 0x2c (CONFIRMED field, live mapping pending)")
            metricRow(title: "Speed", value: formatted(telemetry.speedKmh), unit: "km/h", confidence: "UNCONFIRMED live BLE offset - defaults 0")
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
                Text("\(value) \(unit)").foregroundColor(.cyan).font(.subheadline.monospacedDigit())
            }
            Text(confidence).font(.caption2).foregroundColor(.gray)
        }
        .padding(10).background(Color.white.opacity(0.04)).clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var bleConnectionSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("BLE CONNECTION (READ-ONLY + AUTH/POLL)").font(.caption.weight(.semibold)).foregroundColor(.gray)
            #if canImport(CoreBluetooth)
            kv("State", ble.state.rawValue, valueColor: ble.state == .connectedReadOnly ? .green : .orange)
            kv("Disconnect / timeout", ble.lastDisconnectReason.isEmpty ? "--" : ble.lastDisconnectReason)
            kv("Unauth window", "~3-4.5s (cmd02 auth + cmd37 poll sent to B002 only)")
            kv("Battery Service 180F / 2A19", ble.batteryServicePercent.map { "\($0)%" } ?? "0%", valueColor: .green)
            kv("Last telemetry source", telemetry.source)
            HStack(spacing: 10) {
                Button(ble.state == .scanning ? "Scanning..." : "Scan / Connect NAVEE") { ble.startScan() }
                    .buttonStyle(.borderedProminent).tint(.cyan)
                    .disabled(ble.state == .scanning || ble.state == .connecting || ble.state == .discovering)
                Button("Disconnect") { ble.disconnect() }.buttonStyle(.bordered).tint(.gray)
            }
            Text("Discovers D0FF+180F, reads B001/2A19, subscribes B003/2A19, sends ONLY cmd02 auth/cmd37 poll to B002. No control cmds.")
                .font(.caption2).foregroundColor(.gray)
            #else
            Text("CoreBluetooth unavailable on this platform.").foregroundColor(.gray)
            #endif
        }
        .padding(14)
        .background(Color.white.opacity(0.06))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var rawFramesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("LIVE RAW HEX (READ-ONLY)").font(.caption.weight(.semibold)).foregroundColor(.gray)
            #if canImport(CoreBluetooth)
            rawBlock(title: "B001 (0000B001...) Read", value: ble.lastB001Hex)
            rawBlock(title: "B003 (0000B003...) Notify", value: ble.lastB003Hex)
            rawBlock(title: "Battery 2A19", value: ble.batteryServicePercent.map { String(format: "%02X", $0) } ?? "--")
            Text("Recent frames/log").font(.caption2).foregroundColor(.gray)
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(ble.rawHexLog.suffix(30).enumerated()), id: \.offset) { _, line in
                        Text(line).font(.system(size: 10, weight: .regular, design: .monospaced)).foregroundColor(.white)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }.frame(maxHeight: 180)
            #else
            Text("No BLE data on this platform.").foregroundColor(.gray)
            #endif
        }
        .padding(14)
        .background(Color.white.opacity(0.06))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func rawBlock(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption2).foregroundColor(.gray)
            Text(value).font(.caption.monospaced()).foregroundColor(.white).textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading).padding(8)
                .background(Color.white.opacity(0.04)).clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }

    private var safetySection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("SAFETY / SCOPE").font(.caption.weight(.semibold)).foregroundColor(.gray)
            Text("Strict: no cmd32 lock/light/unit, no uploadTimeCMD, no MPH/KMH toggle. B002 writes limited to cmd02 auth and cmd37 poll only. Unverified fields default to 0.")
                .font(.caption2).foregroundColor(.gray)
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

    private func formatted(_ value: Double?) -> String { String(format: "%.1f", value ?? 0) }
}
