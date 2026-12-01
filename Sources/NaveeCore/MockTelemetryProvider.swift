import Foundation
import Combine

public final class MockTelemetryProvider: TelemetryProvider, ObservableObject {
    private let subject: CurrentValueSubject<DashboardState, Never>
    private let estimator = RangeEstimator()
    private var timer: AnyCancellable?
    private var selectedMode: RideMode = .standard
    private var tick: Int = 0

    public var statePublisher: AnyPublisher<DashboardState, Never> { subject.eraseToAnyPublisher() }
    public var currentState: DashboardState { subject.value }

    public init(initial: DashboardState = .init()) {
        var state = initial
        if state.estimates.isEmpty {
            state.estimates = RangeEstimator().estimate(telemetry: state.telemetry, weather: state.weather)
        }
        self.subject = CurrentValueSubject(state)
    }

    public func start() {
        stop()
        timer = Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.step() }
        step()
    }

    public func stop() {
        timer?.cancel()
        timer = nil
    }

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

    private func step() {
        tick += 1
        var state = subject.value
        let baseSpeed: Double = [12.0, 18.0, 24.0][max(0, RideMode.allCases.firstIndex(of: selectedMode) ?? 1)]
        let speed = max(0, baseSpeed + Double(sin(Double(tick) / 4.0) * 3.0))
        let battery = max(0, 82 - tick / 30)
        let range = Double(battery) * 0.32 * selectedMode.rangeEfficiencyFactor
        let odo = 1243.4 + Double(tick) * 0.003
        let trip = 3.2 + Double(tick) * 0.003
        let total = 1243.0 + Double(tick) * 0.003

        state.telemetry = TelemetrySnapshot(
            timestamp: Date(),
            speedKmh: (speed * 10).rounded() / 10,
            batteryPercent: battery,
            rangeKm: (range * 10).rounded() / 10,
            odoKm: (odo * 10).rounded() / 10,
            tripKm: (trip * 10).rounded() / 10,
            totalMileageKm: (total * 10).rounded() / 10,
            lockStatus: 1,
            lightStatus: 0,
            unitRaw: 0,
            source: "mock"
        )
        state.estimates = estimator.estimate(telemetry: state.telemetry, weather: state.weather)
        subject.send(state)
    }
}
