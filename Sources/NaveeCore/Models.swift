import Foundation

public enum RideMode: String, CaseIterable, Codable, Identifiable {
    case eco = "Eco (Mode 1)"
    case standard = "Standard (Mode 2)"
    case sport = "Sport (Mode 3)"

    public var id: String { rawValue }

    /// Local estimation factor only. Not sent to scooter. Not a confirmed OEM value.
    public var rangeEfficiencyFactor: Double {
        switch self {
        case .eco: return 1.15
        case .standard: return 1.0
        case .sport: return 0.82
        }
    }
}

public enum WeatherCondition: String, CaseIterable, Codable, Identifiable {
    case clear = "Clear"
    case cloudy = "Cloudy"
    case rain = "Rain"
    case snow = "Snow"
    case wind = "Windy"

    public var id: String { rawValue }

    /// Local estimation factor only.
    public var rangeFactor: Double {
        switch self {
        case .clear: return 1.0
        case .cloudy: return 0.98
        case .rain: return 0.90
        case .snow: return 0.80
        case .wind: return 0.93
        }
    }
}

public struct WeatherInput: Codable, Equatable {
    public var temperatureC: Double
    public var windKph: Double
    public var condition: WeatherCondition

    public init(temperatureC: Double = 20, windKph: Double = 5, condition: WeatherCondition = .clear) {
        self.temperatureC = temperatureC
        self.windKph = windKph
        self.condition = condition
    }

    /// Local estimation factor only. Not a confirmed OEM formula.
    public var rangeFactor: Double {
        let tempFactor: Double
        switch temperatureC {
        case ..<0: tempFactor = 0.78
        case 0..<10: tempFactor = 0.88
        case 10..<20: tempFactor = 0.95
        case 20..<30: tempFactor = 1.0
        default: tempFactor = 0.96
        }
        let windPenalty = min(max(windKph, 0) / 100.0 * 0.15, 0.15)
        return max(0.5, tempFactor * condition.rangeFactor * (1.0 - windPenalty))
    }
}

public struct TelemetrySnapshot: Codable, Equatable {
    public var timestamp: Date
    public var speedKmh: Double?          // CONFIRMED presence in app model (EbikeInfo.speed as double) - live source mapping UNKNOWN
    public var batteryPercent: Int?       // CONFIRMED in DTBikeBleData parser (offset 0x22)
    public var rangeKm: Double?           // CONFIRMED in DTBikeBleData parser (offset 0x2c)
    public var odoKm: Double?             // CONFIRMED symbol in EbikeInfo.odo (double) - BLE mapping UNKNOWN
    public var tripKm: Double?            // CONFIRMED symbol in EbikeInfo.trip (double) - BLE mapping UNKNOWN
    public var totalMileageKm: Double?    // CONFIRMED symbol in DeviceSubPageInfo.totalMileage (long long) - unit/scaling UNKNOWN
    public var lockStatus: Int?           // CONFIRMED parser field
    public var lightStatus: Int?          // CONFIRMED parser field
    public var unitRaw: Int?              // CONFIRMED parser field
    public var source: String

    public init(
        timestamp: Date = Date(),
        speedKmh: Double? = nil,
        batteryPercent: Int? = nil,
        rangeKm: Double? = nil,
        odoKm: Double? = nil,
        tripKm: Double? = nil,
        totalMileageKm: Double? = nil,
        lockStatus: Int? = nil,
        lightStatus: Int? = nil,
        unitRaw: Int? = nil,
        source: String = "unknown"
    ) {
        self.timestamp = timestamp
        self.speedKmh = speedKmh
        self.batteryPercent = batteryPercent
        self.rangeKm = rangeKm
        self.odoKm = odoKm
        self.tripKm = tripKm
        self.totalMileageKm = totalMileageKm
        self.lockStatus = lockStatus
        self.lightStatus = lightStatus
        self.unitRaw = unitRaw
        self.source = source
    }
}

public struct RangeEstimate: Codable, Equatable, Identifiable {
    public var id: String { mode.rawValue }
    public var mode: RideMode
    public var estimatedKm: Double
    public var confidenceLabel: String
}

public struct DashboardState: Codable, Equatable {
    public var telemetry: TelemetrySnapshot
    public var weather: WeatherInput
    public var estimates: [RangeEstimate]

    public init(telemetry: TelemetrySnapshot = .init(), weather: WeatherInput = .init(), estimates: [RangeEstimate] = []) {
        self.telemetry = telemetry
        self.weather = weather
        self.estimates = estimates
    }
}
