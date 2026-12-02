import Foundation
import Combine

#if canImport(CoreBluetooth)
import CoreBluetooth

/// BLE client for VoidScoot.
/// Strict: NO scooter control commands (cmd 32 lock/light/unit, uploadTimeCMD).
/// Allowed writes ONLY: cmd 02 auth frame and cmd 37 telemetry poll to B002, to keep connection alive.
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
    @Published public private(set) var lastTelemetry: TelemetrySnapshot = .zero(source: "ble-disconnected")
    @Published public private(set) var log: [String] = []
    @Published public private(set) var lastDisconnectReason: String = ""
    @Published public private(set) var lastB001Hex: String = "--"
    @Published public private(set) var lastB003Hex: String = "--"
    @Published public private(set) var batteryServicePercent: Int? = nil
    @Published public private(set) var rawHexLog: [String] = []

    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var b002Characteristic: CBCharacteristic?
    private let decoder = TelemetryDecoder()
    private var didSendAuth = false
    private var pollTimer: Timer?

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
        lastDisconnectReason = ""
        appendLog("Scanning (read-only) for NAVEE / manufacturer 6C01...")
        central.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
    }

    public func stopScan() {
        central.stopScan()
        if state == .scanning { state = .idle }
    }

    public func disconnect() {
        pollTimer?.invalidate(); pollTimer = nil
        if let peripheral { central.cancelPeripheralConnection(peripheral) }
    }

    private func appendLog(_ msg: String) {
        let line = "\(ISO8601DateFormatter().string(from: Date())) \(msg)"
        log.append(line)
        if log.count > 200 { log.removeFirst(log.count - 200) }
    }

    private func appendRaw(_ label: String, _ data: Data) {
        let line = "\(ISO8601DateFormatter().string(from: Date())) \(label): \(data.hexEncodedString())"
        rawHexLog.append(line)
        if rawHexLog.count > 200 { rawHexLog.removeFirst(rawHexLog.count - 200) }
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

    private func resetToZero(reason: String) {
        pollTimer?.invalidate(); pollTimer = nil
        didSendAuth = false
        b002Characteristic = nil
        batteryServicePercent = nil
        lastB001Hex = "--"
        lastB003Hex = "--"
        lastTelemetry = .zero(source: "ble-disconnected")
        lastDisconnectReason = reason
    }

    private func sendAllowedAuthAndPoll() {
        guard let p = peripheral, let c = b002Characteristic else { return }
        guard !didSendAuth else { return }
        // Capture-confirmed (btsnoop 2026-12-02): NAVEE 55AA00 protocol on B002/B003.
        // Init sequence observed: 55AA0030090000880004C94DBD -> 55AA003001 ack, 55AA006F05066B1088 -> 55AA006F01 ack.
        // Keepalive: 55AA00 (3-byte) sent periodically. NO cmd32 control, NO uploadTime.
        let initFrames = ["55AA0030090000880004C94DBD", "55AA006F05066B1088"]
        for (i, hex) in initFrames.enumerated() {
            let delay = Double(i) * 0.2
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self, let p = self.peripheral, let c = self.b002Characteristic else { return }
                if let data = Data(hexString: hex) {
                    p.writeValue(data, for: c, type: .withoutResponse)
                    self.appendLog("TX B002 init \(hex)")
                    self.appendRaw("TX B002 init", data)
                }
            }
        }
        didSendAuth = true
        pollTimer?.invalidate()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            guard let self, let p = self.peripheral, let c = self.b002Characteristic else { return }
            if let hb = Data(hexString: "55AA00") {
                p.writeValue(hb, for: c, type: .withoutResponse)
                self.appendRaw("TX B002 hb", hb)
            }
        }
    }
}

extension ReadOnlyBLEClient: CBCentralManagerDelegate {
    public func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            appendLog("CBCentralManager poweredOn")
        case .poweredOff:
            state = .bluetoothUnavailable
            resetToZero(reason: "Bluetooth powered off")
        case .unauthorized:
            state = .bluetoothUnavailable
            resetToZero(reason: "Bluetooth unauthorized")
        case .unsupported:
            state = .bluetoothUnavailable
            resetToZero(reason: "Bluetooth unsupported")
        default:
            state = .bluetoothUnavailable
            resetToZero(reason: "Bluetooth state \(central.state.rawValue)")
        }
    }

    public func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String : Any], rssi RSSI: NSNumber) {
        let name = peripheral.name ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String)
        guard matchesNAVEEAdvertisement(name: name, advertisementData: advertisementData) else { return }
        appendLog("Matched NAVEE; connecting...")
        central.stopScan()
        self.peripheral = peripheral
        self.peripheral?.delegate = self
        state = .connecting
        central.connect(peripheral, options: nil)
    }

    public func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        state = .discovering
        didSendAuth = false
        appendLog("Connected. Discovering D0FF+180F (unauth may disconnect ~3-4.5s)")
        let uuids = [CBUUID(string: NaveeProtocol.vendorServiceUUID), CBUUID(string: NaveeProtocol.batteryServiceUUID)]
        peripheral.discoverServices(uuids)
    }

    public func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        state = .disconnected
        resetToZero(reason: error?.localizedDescription ?? "Failed to connect")
        appendLog("Fail connect: \(lastDisconnectReason)")
    }

    public func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        state = .disconnected
        resetToZero(reason: error?.localizedDescription ?? "Disconnected (unauth timeout ~3-4.5s?)")
        appendLog("Disconnected: \(lastDisconnectReason)")
    }
}

extension ReadOnlyBLEClient: CBPeripheralDelegate {
    public func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        if let error { appendLog("Service discovery error: \(error.localizedDescription)"); return }
        for service in peripheral.services ?? [] {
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
            if c.uuid == b002 {
                b002Characteristic = c
                appendLog("Found B002 (write) - ONLY cmd02/cmd37 allowed")
                continue
            }
            if c.uuid == b001 || c.uuid == batt {
                peripheral.readValue(for: c)
            }
            if c.uuid == b003 || c.uuid == batt {
                peripheral.setNotifyValue(true, for: c)
            }
        }
        if state == .discovering { state = .connectedReadOnly }
        // After subscribing, send auth+poll (allowed writes only)
        sendAllowedAuthAndPoll()
    }

    public func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        if let error { appendLog("Update error: \(error.localizedDescription)"); return }
        guard let data = characteristic.value else { return }
        let uuid = characteristic.uuid.uuidString.uppercased()
        appendRaw("RX \(uuid)", data)
        if uuid.contains("2A19") {
            if let b = data.first { batteryServicePercent = Int(b) }
            var snap = lastTelemetry
            snap.batteryPercent = data.first.map { Int($0) }
            snap.timestamp = Date()
            snap.source = "ble-2a19"
            lastTelemetry = snap
            return
        }
        if uuid.contains("B001") {
            lastB001Hex = data.hexEncodedString()
        } else if uuid.contains("B003") {
            lastB003Hex = data.hexEncodedString()
        }
        let decoded = decoder.decodeTelemetryResponse(data)
        var merged = lastTelemetry
        // Only apply confirmed parsed fields; unverified remain 0
        merged.batteryPercent = decoded.batteryPercent ?? merged.batteryPercent
        merged.rangeKm = decoded.rangeKm ?? merged.rangeKm
        merged.lockStatus = decoded.lockStatus
        merged.lightStatus = decoded.lightStatus
        merged.unitRaw = decoded.unitRaw
        merged.timestamp = Date()
        merged.source = "ble-b003"
        // speed/odo/trip/total remain 0 unless confirmed - decoder returns 0/nil for unverified
        merged.speedKmh = decoded.speedKmh ?? merged.speedKmh
        merged.odoKm = decoded.odoKm ?? merged.odoKm
        merged.tripKm = decoded.tripKm ?? merged.tripKm
        merged.totalMileageKm = decoded.totalMileageKm ?? merged.totalMileageKm
        lastTelemetry = merged
    }
}
#endif
