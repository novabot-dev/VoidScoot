import Foundation
import Combine

public protocol TelemetryProvider: AnyObject {
    var statePublisher: AnyPublisher<DashboardState, Never> { get }
    var currentState: DashboardState { get }
    func start()
    func stop()
    func updateWeather(_ weather: WeatherInput)
    func selectMode(_ mode: RideMode)
}
