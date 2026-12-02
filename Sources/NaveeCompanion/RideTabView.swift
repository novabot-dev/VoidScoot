import SwiftUI
import NaveeCore

struct RideTabView: View {
    @ObservedObject var provider: MockTelemetryProvider
    #if canImport(CoreBluetooth)
    @ObservedObject var ble: ReadOnlyBLEClient
    #endif
    @Binding var weather: WeatherInput
    @Binding var selectedMode: RideMode

    private var telemetry: TelemetrySnapshot {
        #if canImport(CoreBluetooth)
        if ble.state == .connectedReadOnly { return ble.lastTelemetry }
        #endif
        return provider.currentState.telemetry
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                speedGauge
                batteryReadout
                rangeSection
                dataStatus
            }
            .padding(16)
        }
        .background(Color.black.ignoresSafeArea())
    }

    private var currentSpeed: Double { telemetry.speedKmh ?? 0 }
    private var currentBattery: Int {
        #if canImport(CoreBluetooth)
        if let p = ble.batteryServicePercent { return p }
        #endif
        return telemetry.batteryPercent ?? 0
    }

    private var speedGauge: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .trim(from: 0.15, to: 0.85)
                    .stroke(Color.white.opacity(0.08), style: StrokeStyle(lineWidth: 18, lineCap: .round))
                    .rotationEffect(.degrees(90))
                Circle()
                    .trim(from: 0.15, to: gaugeProgress)
                    .stroke(AngularGradient(colors: [.cyan, .blue], center: .center), style: StrokeStyle(lineWidth: 18, lineCap: .round))
                    .rotationEffect(.degrees(90))
                VStack(spacing: 2) {
                    Text(String(format: "%.0f", currentSpeed))
                        .font(.system(size: 56, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text("km/h").font(.caption.weight(.semibold)).foregroundColor(.gray)
                    Text(speedStatusLabel).font(.caption2).foregroundColor(.gray).multilineTextAlignment(.center)
                }
            }
            .frame(width: 240, height: 240)
            Text("SPEED").font(.caption.weight(.semibold)).foregroundColor(.gray)
        }
        .padding(.top, 8)
    }

    private var gaugeProgress: CGFloat {
        let maxSpeed: Double = 60
        let speed = min(max(currentSpeed, 0), maxSpeed)
        return 0.15 + CGFloat(speed / maxSpeed) * 0.70
    }

    private var speedStatusLabel: String {
        #if canImport(CoreBluetooth)
        if ble.state != .connectedReadOnly { return "Waiting for BLE / unverified offset" }
        return currentSpeed == 0 ? "Connected - speed offset unverified" : "Live (verify offset/scaling)"
        #else
        return "Waiting for BLE / unverified offset"
        #endif
    }

    private var batteryReadout: some View {
        VStack(spacing: 10) {
            HStack {
                Text("BATTERY").font(.caption.weight(.semibold)).foregroundColor(.gray)
                Spacer()
                Text("\(currentBattery)%")
                    .font(.system(size: 34, weight: .semibold, design: .rounded))
                    .foregroundColor(.green)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.08))
                    RoundedRectangle(cornerRadius: 6)
                        .fill(batteryColor)
                        .frame(width: geo.size.width * CGFloat(max(0, min(currentBattery, 100))) / 100.0)
                }
            }.frame(height: 12)
            Text(batteryStatusLabel).font(.caption2).foregroundColor(.gray).frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .background(Color.white.opacity(0.06))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var batteryColor: Color {
        if currentBattery > 40 { return .green }
        if currentBattery > 20 { return .orange }
        return .red
    }

    private var batteryStatusLabel: String {
        #if canImport(CoreBluetooth)
        if ble.batteryServicePercent != nil { return "Battery Service 180F / 2A19 (read-only)" }
        if ble.state == .connectedReadOnly { return "Connected - awaiting 2A19/confirmed telemetry" }
        return "Waiting for BLE 2A19 / verified telemetry"
        #else
        return "Waiting for BLE 2A19 / verified telemetry"
        #endif
    }

    private var rangeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("LOCAL 3-MODE WEATHER RANGE").font(.caption.weight(.semibold)).foregroundColor(.gray)
            Text("Local estimate only. No scooter writes. Uses telemetry + weather + mode factor.").font(.caption2).foregroundColor(.gray)
            Picker("Mode", selection: $selectedMode) {
                ForEach(RideMode.allCases) { mode in Text(mode.rawValue).tag(mode) }
            }
            .pickerStyle(.segmented)
            .onChange(of: selectedMode) { newValue in provider.selectMode(newValue) }

            ForEach(provider.currentState.estimates) { estimate in
                let isSelected = estimate.mode == selectedMode
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(estimate.mode.rawValue).font(.subheadline.weight(.medium)).foregroundColor(.white)
                        Text(estimate.confidenceLabel).font(.caption2).foregroundColor(.gray)
                    }
                    Spacer()
                    Text(String(format: "%.1f km", estimate.estimatedKm))
                        .font(.headline.monospacedDigit())
                        .foregroundColor(isSelected ? .cyan : .white)
                }
                .padding(12)
                .background(Color.white.opacity(isSelected ? 0.10 : 0.04))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            weatherInputs
        }
        .padding(16)
        .background(Color.white.opacity(0.06))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var weatherInputs: some View {
        VStack(alignment: .leading, spacing: 10) {
            Divider().background(Color.white.opacity(0.1))
            Text("WEATHER (LOCAL)").font(.caption2.weight(.semibold)).foregroundColor(.gray)
            VStack(alignment: .leading) {
                Text("Temperature: \(Int(weather.temperatureC))°C").font(.caption).foregroundColor(.white)
                Slider(value: $weather.temperatureC, in: -10...45, step: 1) { _ in provider.updateWeather(weather) }
            }
            VStack(alignment: .leading) {
                Text("Wind: \(Int(weather.windKph)) km/h").font(.caption).foregroundColor(.white)
                Slider(value: $weather.windKph, in: 0...60, step: 1) { _ in provider.updateWeather(weather) }
            }
            Picker("Condition", selection: $weather.condition) {
                ForEach(WeatherCondition.allCases) { c in Text(c.rawValue).tag(c) }
            }
            .pickerStyle(.menu)
            .onChange(of: weather.condition) { _ in provider.updateWeather(weather) }
        }
    }

    private var dataStatus: some View {
        Text("Read-only. No B002 control writes (only cmd02 auth/cmd37 poll). No MPH/KMH toggle. Unverified fields default to 0.")
            .font(.caption2).foregroundColor(.gray).frame(maxWidth: .infinity, alignment: .leading)
    }
}
