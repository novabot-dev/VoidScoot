import Foundation
import Combine

#if canImport(CoreBluetooth)
import CoreBluetooth

/// READ-ONLY BLE client (strict).
/// - NEVER writes to any characteristic (no B002 writes, no control commands).
/// - Scans for "NAVEE" name or manufacturer data prefix 6C 01.
public final class ReadOnlyBLEClient: NSObject, ObservableObject {
    public enum ConnectionState: String {
        case idle = "idle"
        case bluetoothUnavailable = "bluetoothUnavailable"
        case scanning = "scanning"
        case connecting = "connecting"
        case discovering = "discovering"
        case connectedReadOnly = "connectedReadOnly"
        case disconnected = "disconnected"
    }

    @Published public private(set) var state: ConnectionState = .idle
    @Published public private(set) var lastTelemetry: TelemetrySnapshot = .init(source: "ble")
    @Published public private(set) var log: [String] = []
    @Published public private(set) var lastDisconnectReason: String = ""
    @Published public private(set) var lastB001Hex: String = "--"
    @Published public private(set) var lastB003Hex: String = "--"
    @Published public private(set) var batteryServicePercent: Int? = nil
    @Published public private(set) var b001NotifiedHex: String = "--"

    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private let decoder = TelemetryDecoder()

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
        appendLog("Scanning (read-only) for NAVEE / manufacturer 6C01...")
        // Scan broadly then filter by name/manufacturer data in didDiscover.
        central.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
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

    private func hexString(from data: Data) -> String {
        data.map { String(format: "%02X", $0) }.joined(separator: " ")
    }

    private func handleIncomingVendorData(_ data: Data, characteristicUUID: String) {
        let hex = hexString(from: data)
        if characteristicUUID.uppercased().contains("B001") {
            lastB001Hex = hex
        } else if characteristicUUID.uppercased().contains("B003") {
            lastB003Hex = hex
            b001NotifiedHex = hex // surface B003 notify bytes
        }
        // Decode via existing decoder when payload shape matches
        let snapshot = decoder.decodeTelemetryResponse(data)
        // Merge: prefer decoded battery/range/lock/light if present
        var merged = lastTelemetry
        if snapshot.batteryPercent != nil { merged.batteryPercent = snapshot.batteryPercent }
        if snapshot.rangeKm != nil { merged.rangeKm = snapshot.rangeKm }
        if snapshot.lockStatus != nil { merged.lockStatus = snapshot.lockStatus }
        if snapshot.lightStatus != nil { merged.lightStatus = snapshot.lightStatus }
        if snapshot.unitRaw != nil { merged.unitRaw = snapshot.unitRaw }
        merged.timestamp = Date()
        merged.source = "ble-readonly"
        lastTelemetry = merged
        appendLog("RX \(characteristicUUID): \(data.count) bytes \(hex)")
    }

    private func matchesNAVEEAdvertisement(name: String?, advertisementData: [String: Any]) -> Bool {
        if let name = name, name.uppercased().contains("NAVEE") { return true }
        if let mfg = advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data, mfg.count >= 2 {
            if mfg[0] == NaveeProtocol.manufacturerDataPrefix[0] && mfg[1] == NaveeProtocol.manufacturerDataPrefix[1] {
                return true
            }
        }
        return false
    }
}

extension ReadOnlyBLEClient: CBCentralManagerDelegate {
    public func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            appendLog("CBCentralManager poweredOn")
        case .poweredOff:
            state = .bluetoothUnavailable
            appendLog("Bluetooth powered off")
        case .unauthorized:
            state = .bluetoothUnavailable
            appendLog("Bluetooth unauthorized")
        case .unsupported:
            state = .bluetoothUnavailable
            appendLog("Bluetooth unsupported")
        default:
            state = .bluetoothUnavailable
            appendLog("CBCentralManager state: \(central.state.rawValue)")
        }
    }

    public func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String : Any], rssi RSSI: NSNumber) {
        let name = peripheral.name ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String)
        appendLog("Discovered \(name ?? "unknown") RSSI=\(RSSI)")
        guard matchesNAVEEAdvertisement(name: name, advertisementData: advertisementData) else { return }
        appendLog("Matched NAVEE advertisement; connecting (read-only)...")
        central.stopScan()
        self.peripheral = peripheral
        self.peripheral?.delegate = self
        state = .connecting
        central.connect(peripheral, options: nil)
    }

    public func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        state = .discovering
        appendLog("Connected (read-only). Discovering services (D0FF, 180F). Unauth may disconnect in ~4.5s.")
        let uuids = [
            CBUUID(string: NaveeProtocol.vendorServiceUUID),
            CBUUID(string: NaveeProtocol.batteryServiceUUID)
        ]
        peripheral.discoverServices(uuids)
    }

    public func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        state = .disconnected
        lastDisconnectReason = error?.localizedDescription ?? "Failed to connect"
        appendLog("Fail to connect: \(lastDisconnectReason)")
    }

    public func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        state = .disconnected
        lastDisconnectReason = error?.localizedDescription ?? "Disconnected"
        appendLog("Disconnected: \(lastDisconnectReason) (note: unauthenticated connections may drop in ~4.5s)")
    }
}

extension ReadOnlyBLEClient: CBPeripheralDelegate {
    public func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        if let error { appendLog("Service discovery error: \(error.localizedDescription)"); return }
        for service in peripheral.services ?? [] {
            appendLog("Service \(service.uuid.uuidString)")
            peripheral.discoverCharacteristics(nil, for: service)
        }
    }

    public func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        if let error { appendLog("Char discovery error: \(error.localizedDescription)"); return }
        let b001 = CBUUID(string: NaveeProtocol.b001ReadUUID)
        let b002 = CBUUID(string: NaveeProtocol.b002WriteUUID_DO_NOT_WRITE)
        let b003 = CBUUID(string: NaveeProtocol.b003NotifyUUID)
        let batt = CBUUID(string: NaveeProtocol.batteryLevelUUID)

        for c in service.characteristics ?? [] {
            appendLog("Char \(c.uuid.uuidString) props=\(c.properties.rawValue)")
            // STRICT READ-ONLY: never write to B002 or any char.
            if c.uuid == b002 {
                appendLog("Skipping B002 (write) - read-only enforced.")
                continue
            }
            if c.uuid == b001 || c.uuid == batt {
                peripheral.readValue(for: c) // read immediately
                appendLog("Read request sent to \(c.uuid.uuidString)")
            }
            if c.uuid == b003 || c.uuid == batt {
                peripheral.setNotifyValue(true, for: c) // subscribe notifications
                appendLog("Notify enabled for \(c.uuid.uuidString)")
            }
        }
        // If we have at least discovered, mark connected
        if state == .discovering { state = .connectedReadOnly }
    }

    public func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        if let error { appendLog("Update error: \(error.localizedDescription)"); return }
        guard let data = characteristic.value else { return }
        let uuid = characteristic.uuid.uuidString.uppercased()
        if uuid.contains("2A19") {
            // Battery Service 2A19: single byte percent
            if let b = data.first {
                batteryServicePercent = Int(b)
            }
            appendLog("BatteryService 2A19 raw=\(hexString(from: data))")
        } else if uuid.contains("B001") {
            handleIncomingVendorData(data, characteristicUUID: uuid)
            lastB001Hex = hexString(from: data)
        } else if uuid.contains("B003") {
            handleIncomingVendorData(data, characteristicUUID: uuid)
            lastB003Hex = hexString(from: data)
        } else {
            appendLog("RX unknown char \(uuid): \(hexString(from: data))")
        }
    }
}
#endif
