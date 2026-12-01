import Foundation
import Combine

#if canImport(CoreBluetooth)
import CoreBluetooth

/// READ-ONLY BLE scaffold.
/// - NO writeValue calls.
/// - NO control commands.
/// - NO auth/time/unit writes.
/// - Only scan/connect/discover/read/notify handling is intended.
/// Unconfirmed protocol details (GATT UUIDs, checksum validation, full packet semantics)
/// are intentionally isolated and marked UNKNOWN.
public final class ReadOnlyBLEClient: NSObject, ObservableObject {
    public enum ConnectionState: String {
        case idle
        case bluetoothUnavailable
        case scanning
        case connecting
        case discovering
        case connectedReadOnly
        case disconnected
    }

    @Published public private(set) var state: ConnectionState = .idle
    @Published public private(set) var lastTelemetry: TelemetrySnapshot = .init(source: "ble")
    @Published public private(set) var log: [String] = []

    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private let decoder = TelemetryDecoder()

    /// UNKNOWN: set these from confirmed captures/Ghidra before real use.
    public var serviceUUIDs: [CBUUID] = []          // e.g. from confirmed GATT discovery
    public var notifyCharacteristicUUIDs: [CBUUID] = [] // CONFIRM before use
    public var readCharacteristicUUIDs: [CBUUID] = []   // CONFIRM before use

    public override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: .main)
    }

    public func startScan() {
        guard central.state == .poweredOn else {
            state = .bluetoothUnavailable
            appendLog("Bluetooth not powered on; scan deferred")
            return
        }
        state = .scanning
        appendLog("Scanning (read-only). No write commands will be sent.")
        central.scanForPeripherals(withServices: serviceUUIDs.isEmpty ? nil : serviceUUIDs, options: nil)
    }

    public func stopScan() {
        central.stopScan()
        if state == .scanning { state = .idle }
    }

    public func disconnect() {
        if let peripheral { central.cancelPeripheralConnection(peripheral) }
    }

    private func appendLog(_ msg: String) {
        let line = "\(ISO8601DateFormatter().string(from: Date())) \(msg)"
        log.append(line)
        if log.count > 200 { log.removeFirst(log.count - 200) }
    }

    private func handleIncomingData(_ data: Data) {
        // READ-ONLY: decode only. Never respond with writes.
        let snapshot = decoder.decodeTelemetryResponse(data)
        lastTelemetry = snapshot
        appendLog("Received \(data.count) bytes; decoded read-only telemetry snapshot")
    }
}

extension ReadOnlyBLEClient: CBCentralManagerDelegate {
    public func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            appendLog("CBCentralManager poweredOn")
        default:
            state = .bluetoothUnavailable
            appendLog("CBCentralManager state: \(central.state.rawValue)")
        }
    }

    public func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String : Any], rssi RSSI: NSNumber) {
        appendLog("Discovered \(peripheral.name ?? "unknown") RSSI=\(RSSI)")
        // In a real app, filter by confirmed identifiers. For scaffold, connect only when explicitly extended.
        self.peripheral = peripheral
        self.peripheral?.delegate = self
    }

    public func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        state = .discovering
        appendLog("Connected (read-only). Discovering services.")
        peripheral.discoverServices(serviceUUIDs.isEmpty ? nil : serviceUUIDs)
    }

    public func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        state = .disconnected
        appendLog("Disconnected: \(error?.localizedDescription ?? "ok")")
    }
}

extension ReadOnlyBLEClient: CBPeripheralDelegate {
    public func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        for service in peripheral.services ?? [] {
            appendLog("Service \(service.uuid)")
            peripheral.discoverCharacteristics(nil, for: service)
        }
    }

    public func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        for c in service.characteristics ?? [] {
            appendLog("Char \(c.uuid) properties=\(c.properties.rawValue)")
            if c.properties.contains(.notify) {
                peripheral.setNotifyValue(true, for: c) // READ-ONLY subscription
            }
            if c.properties.contains(.read) {
                peripheral.readValue(for: c) // READ-ONLY
            }
        }
        state = .connectedReadOnly
    }

    public func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard error == nil, let data = characteristic.value else { return }
        handleIncomingData(data)
    }
}
#endif
