import Foundation
import Combine

/// Idle provider: no fake moving data. Defaults to 0 until verified BLE telemetry arrives.
public final class MockTelemetryProvider: TelemetryProvider, ObservableObject {
    private let subject: CurrentValueSubject<DashboardState, Never>
    private let estimator = RangeEstimator()
    private var selectedMode: RideMode = .standard

    public var statePublisher: AnyPublisher<DashboardState, Never> { subject.eraseToAnyPublisher() }
    public var currentState: DashboardState { subject.value }

    public init(initial: DashboardState = .init(telemetry: .zero(source: "awaiting-ble"))) {
        var state = initial
        if state.telemetry.source == "unknown" { state.telemetry = .zero(source: "awaiting-ble") }
        state.estimates = estimator.estimate(telemetry: state.telemetry, weather: state.weather)
        self.subject = CurrentValueSubject(state)
    }

    public func start() {
        // No fake movement. Keep zeros until real verified telemetry is wired.
        var state = subject.value
        if state.telemetry.speedKmh == nil { state.telemetry = .zero(source: "awaiting-ble") }
        state.estimates = estimator.estimate(telemetry: state.telemetry, weather: state.weather)
        subject.send(state)
    }

    public func stop() {}

    public func updateWeather(_ weather: WeatherInput) {
        var state = subject.value
        state.weather = weather
        state.estimates = estimator.estimate(telemetry: state.telemetry, weather: weather)
        subject.send(state)
    }

    public func selectMode(_ mode: RideMode) {
        selectedMode = mode
        var state = subject.value
        state.estimates = estimator.estimate(telemetry: state.telemetry, weather: state.weather)
        subject.send(state)
    }

    public func selectedRideMode() -> RideMode { selectedMode }
}
