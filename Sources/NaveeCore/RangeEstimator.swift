import Foundation

/// Local-only remaining range estimator. No scooter writes, no network calls required.
public struct RangeEstimator {
    public init() {}

    public func estimate(telemetry: TelemetrySnapshot, weather: WeatherInput) -> [RangeEstimate] {
        let baseKm = baseRangeKm(from: telemetry)
        return RideMode.allCases.map { mode in
            let km = max(0, baseKm * mode.rangeEfficiencyFactor * weather.rangeFactor)
            return RangeEstimate(
                mode: mode,
                estimatedKm: (km * 10).rounded() / 10,
                confidenceLabel: telemetry.rangeKm != nil ? "Based on scooter range + local factors" : "Estimated from battery + local factors"
            )
        }
    }

    private func baseRangeKm(from telemetry: TelemetrySnapshot) -> Double {
        if let rangeKm = telemetry.rangeKm, rangeKm > 0 {
            return rangeKm
        }
        // Fallback local estimate when scooter range is unavailable. Not a confirmed OEM formula.
        let battery = Double(max(0, min(100, telemetry.batteryPercent ?? 0)))
        let assumedMaxKmAt100 = 30.0
        return (battery / 100.0) * assumedMaxKmAt100
    }
}
