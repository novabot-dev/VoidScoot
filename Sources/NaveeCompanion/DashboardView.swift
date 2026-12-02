import SwiftUI
import NaveeCore

public struct DashboardView: View {
    @ObservedObject private var provider: MockTelemetryProvider
    #if canImport(CoreBluetooth)
    @ObservedObject private var ble: ReadOnlyBLEClient
    #endif
    @State private var weather: WeatherInput = .init()
    @State private var selectedMode: RideMode = .standard

    #if canImport(CoreBluetooth)
    public init(provider: MockTelemetryProvider, ble: ReadOnlyBLEClient) {
        self.provider = provider
        self.ble = ble
    }
    #else
    public init(provider: MockTelemetryProvider) {
        self.provider = provider
    }
    #endif

    public var body: some View {
        TabView {
            rideTab
                .tabItem {
                    Label("Ride", systemImage: "speedometer")
                }

            everythingTab
                .tabItem {
                    Label("Everything", systemImage: "list.bullet.rectangle")
                }
        }
        .accentColor(.cyan)
        .onAppear {
            provider.start()
            weather = provider.currentState.weather
            selectedMode = provider.selectedRideMode()
        }
        .onDisappear { provider.stop() }
    }

    private var rideTab: some View {
        NavigationView {
            #if canImport(CoreBluetooth)
            RideTabView(provider: provider, ble: ble, weather: $weather, selectedMode: $selectedMode)
                .navigationTitle("Ride")
                .navigationBarTitleDisplayMode(.inline)
            #else
            RideTabView(provider: provider, weather: $weather, selectedMode: $selectedMode)
                .navigationTitle("Ride")
                .navigationBarTitleDisplayMode(.inline)
            #endif
        }
        .navigationViewStyle(.stack)
    }

    private var everythingTab: some View {
        NavigationView {
            #if canImport(CoreBluetooth)
            EverythingTabView(provider: provider, ble: ble)
                .navigationTitle("Everything")
                .navigationBarTitleDisplayMode(.inline)
            #else
            EverythingTabView(provider: provider)
                .navigationTitle("Everything")
                .navigationBarTitleDisplayMode(.inline)
            #endif
        }
        .navigationViewStyle(.stack)
    }
}
