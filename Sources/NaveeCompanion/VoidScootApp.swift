import SwiftUI
import NaveeCore

@main
public struct VoidScootApp: App {
    @StateObject private var provider = MockTelemetryProvider()

    public init() {}

    public var body: some Scene {
        WindowGroup {
            DashboardView(provider: provider)
                .preferredColorScheme(.dark)
        }
    }
}
