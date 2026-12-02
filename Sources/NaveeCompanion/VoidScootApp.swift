import SwiftUI
import NaveeCore

@main
public struct VoidScootApp: App {
    @StateObject private var provider = MockTelemetryProvider()
    #if canImport(CoreBluetooth)
    @StateObject private var ble = ReadOnlyBLEClient()
    #endif

    public init() {}

    public var body: some Scene {
        WindowGroup {
            #if canImport(CoreBluetooth)
            DashboardView(provider: provider, ble: ble)
                .preferredColorScheme(.dark)
            #else
            DashboardView(provider: provider)
                .preferredColorScheme(.dark)
            #endif
        }
    }
}
