import SwiftUI
import NaveeCore

public struct DashboardView: View {
    @ObservedObject private var provider: MockTelemetryProvider
    @State private var weather: WeatherInput = .init()
    @State private var selectedMode: RideMode = .standard

    public init(provider: MockTelemetryProvider) {
        self.provider = provider
    }

    public var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    telemetryGrid
                    rangeSection
                    weatherSection
                    footer
                }
                .padding(16)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("VoidScoot")
            .navigationBarTitleDisplayMode(.inline)
        }
        .navigationViewStyle(.stack)
        .onAppear {
            provider.start()
            weather = provider.currentState.weather
            selectedMode = provider.selectedRideMode()
        }
        .onDisappear { provider.stop() }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Read-only dashboard")
                    .font(.subheadline)
                    .foregroundColor(.gray)
                Text(provider.currentState.telemetry.source.uppercased())
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.08))
                    .clipShape(Capsule())
            }
            Spacer()
            Circle()
                .fill(Color.green.opacity(0.9))
                .frame(width: 8, height: 8)
            Text("LIVE")
                .font(.caption.weight(.semibold))
                .foregroundColor(.green)
        }
    }

    private var telemetryGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            card(title: "SPEED", value: formatted(provider.currentState.telemetry.speedKmh), unit: "km/h", accent: .cyan)
            card(title: "BATTERY", value: formattedInt(provider.currentState.telemetry.batteryPercent), unit: "%", accent: .green)
            card(title: "SCOOTER RANGE", value: formatted(provider.currentState.telemetry.rangeKm), unit: "km", accent: .orange)
            card(title: "TRIP", value: formatted(provider.currentState.telemetry.tripKm), unit: "km", accent: .purple)
            card(title: "ODOMETER", value: formatted(provider.currentState.telemetry.odoKm), unit: "km", accent: .blue)
            card(title: "TOTAL MILEAGE", value: formatted(provider.currentState.telemetry.totalMileageKm), unit: "km", accent: .teal)
        }
    }

    private func card(title: String, value: String, unit: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundColor(.gray)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                Text(unit)
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            Rectangle()
                .fill(accent.opacity(0.8))
                .frame(height: 2)
                .clipShape(Capsule())
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.06))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var rangeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("DYNAMIC REMAINING RANGE")
                .font(.caption.weight(.semibold))
                .foregroundColor(.gray)
            Text("Local estimate only. Uses live telemetry + weather + mode factor. No scooter writes.")
                .font(.caption2)
                .foregroundColor(.gray)

            Picker("Estimation mode", selection: $selectedMode) {
                ForEach(RideMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: selectedMode) { newValue in
                provider.selectMode(newValue)
            }

            ForEach(provider.currentState.estimates) { estimate in
                estimateRow(estimate)
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.06))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func estimateRow(_ estimate: RangeEstimate) -> some View {
        let isSelected = estimate.mode == selectedMode
        let valueText = String(format: "%.1f km", estimate.estimatedKm)
        let bgOpacity = isSelected ? 0.10 : 0.04
        let fg: Color = isSelected ? .cyan : .white
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(estimate.mode.rawValue)
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(.white)
                Text(estimate.confidenceLabel)
                    .font(.caption2)
                    .foregroundColor(.gray)
            }
            Spacer()
            Text(valueText)
                .font(.headline.monospacedDigit())
                .foregroundColor(fg)
        }
        .padding(12)
        .background(Color.white.opacity(bgOpacity))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var weatherSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("WEATHER INPUTS (LOCAL)")
                .font(.caption.weight(.semibold))
                .foregroundColor(.gray)

            VStack(alignment: .leading) {
                Text("Temperature: \(Int(weather.temperatureC))°C")
                    .font(.caption)
                    .foregroundColor(.white)
                Slider(value: $weather.temperatureC, in: -10...45, step: 1) { _ in
                    provider.updateWeather(weather)
                }
            }

            VStack(alignment: .leading) {
                Text("Wind: \(Int(weather.windKph)) km/h")
                    .font(.caption)
                    .foregroundColor(.white)
                Slider(value: $weather.windKph, in: 0...60, step: 1) { _ in
                    provider.updateWeather(weather)
                }
            }

            Picker("Condition", selection: $weather.condition) {
                ForEach(WeatherCondition.allCases) { c in
                    Text(c.rawValue).tag(c)
                }
            }
            .pickerStyle(.menu)
            .onChange(of: weather.condition) { _ in
                provider.updateWeather(weather)
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.06))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Read-only by design")
                .font(.caption.weight(.semibold))
                .foregroundColor(.white)
            Text("No lock/light/unit/control writes. No MPH/KMH toggle. Protocol fields marked CONFIRMED/HYPOTHESIS/UNKNOWN in NAVEE_REVERSE_ENGINEERING.txt.")
                .font(.caption2)
                .foregroundColor(.gray)
        }
        .padding(.vertical, 8)
    }

    private func formatted(_ value: Double?) -> String {
        guard let value else { return "--" }
        return String(format: "%.1f", value)
    }

    private func formattedInt(_ value: Int?) -> String {
        guard let value else { return "--" }
        return "\(value)"
    }
}
