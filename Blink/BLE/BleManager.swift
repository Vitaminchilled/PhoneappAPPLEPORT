import CoreBluetooth
import Combine
import Foundation

/// Firmware command bytes supported by `firmware/esp32_command_node.ino`.
enum BleCommand: UInt8, Equatable {
    case off = 0x00
    case blink = 0x01
    case solidOn = 0x02
    case heartbeat = 0x03

    /// Encodes the command into the single ASCII byte expected by ESP32_Command_Node (`'0'`, `'1'`, `'2'`, `'H'`).
    var encodedData: Data {
        switch self {
        case .off: return Data([UInt8(ascii: "0")])
        case .blink: return Data([UInt8(ascii: "1")])
        case .solidOn: return Data([UInt8(ascii: "2")])
        case .heartbeat: return Data([UInt8(ascii: "H")])
        }
    }

    var label: String {
        switch self {
        case .off: return "Off"
        case .blink: return "Blink"
        case .solidOn: return "Solid On"
        case .heartbeat: return "Heartbeat"
        }
    }
}

enum BleConnectionState: String, Equatable {
    case disconnected = "Disconnected"
    case connecting = "Connecting"
    case connected = "Connected"
}

struct DiscoveredBleDevice: Identifiable, Equatable {
    let id: UUID
    let name: String
    let rssi: Int
    let peripheral: CBPeripheral?

    static func == (lhs: DiscoveredBleDevice, rhs: DiscoveredBleDevice) -> Bool {
        lhs.id == rhs.id && lhs.name == rhs.name && lhs.rssi == rhs.rssi
    }
}

/// CoreBluetooth central manager handling ESP32_Command_Node discovery, state restoration,
/// auto-reconnection with exponential backoff, heartbeat keepalive, and a write-retry queue.
final class BleManager: NSObject, ObservableObject {

    static let shared = BleManager()

    static let defaultDeviceName = "ESP32_Command_Node"
    static let serviceUUID = CBUUID(string: "0000FFE0-0000-1000-8000-00805F9B34FB")
    static let characteristicUUID = CBUUID(string: "0000FFE1-0000-1000-8000-00805F9B34FB")
    static let customSpecServiceUUID = CBUUID(string: "19B10000-E8F2-537E-4F6C-D104768A1214")
    static let customSpecCharacteristicUUID = CBUUID(string: "19B10001-E8F2-537E-4F6C-D104768A1214")
    static let supportedServiceUUIDs: [CBUUID] = [serviceUUID, customSpecServiceUUID]
    static let supportedCharacteristicUUIDs: [CBUUID] = [characteristicUUID, customSpecCharacteristicUUID]
    static let restoreIdentifier = "com.vitaminchilled.blink.ble.central"

    static let maxWriteRetries = 3
    static let writeRetryDelaySeconds: TimeInterval = 0.5
    static let initialReconnectDelaySeconds: TimeInterval = 2.0
    static let maxReconnectDelaySeconds: TimeInterval = 30.0
    static let maxReconnectAttempts = 8
    static let heartbeatIntervalSeconds: TimeInterval = 30.0
    static let scanDurationSeconds: TimeInterval = 10.0
    static let maxQueueSize = 20

    private struct PendingWrite {
        let command: BleCommand
        var retriesRemaining: Int
    }

    // MARK: - Published UI State

    @Published private(set) var bluetoothState: CBManagerState = .unknown
    @Published private(set) var isScanning: Bool = false
    @Published private(set) var isConnected: Bool = false
    @Published private(set) var connectionState: BleConnectionState = .disconnected
    @Published private(set) var connectedDeviceName: String?
    @Published private(set) var connectedDeviceIdentifier: String?
    @Published private(set) var statusMessage: String = "Ready to scan for ESP32"
    @Published private(set) var discoveredDevices: [DiscoveredBleDevice] = []
    @Published private(set) var lastWriteSucceeded: Bool?
    @Published private(set) var reconnectAttempt: Int = 0
    @Published var filterEsp32Only: Bool = true

    // MARK: - Internal State

    private var centralManager: CBCentralManager?
    private var activePeripheral: CBPeripheral?
    private var writableCharacteristic: CBCharacteristic?

    private var autoReconnectEnabled = false
    private var targetIdentifier: String?
    private var targetDeviceName: String?
    private var hasAttemptedFallbackServiceDiscovery = false

    private let queueLock = NSLock()
    private var pendingWrites: [PendingWrite] = []
    private var activeWrite: PendingWrite?
    private var mostRecentQueuedCommand: BleCommand?

    private var scanStopWorkItem: DispatchWorkItem?
    private var reconnectWorkItem: DispatchWorkItem?
    private var heartbeatTimer: Timer?

    deinit {
        scanStopWorkItem?.cancel()
        reconnectWorkItem?.cancel()
        heartbeatTimer?.invalidate()
    }

    /// Computes exponential reconnect backoff: 2s, 4s, 8s, 16s, capped at 30s.
    static func calculateBackoffDelaySeconds(attempt: Int) -> TimeInterval {
        let safeAttempt = max(1, attempt)
        let multiplier = pow(2.0, Double(min(safeAttempt - 1, 5)))
        return min(initialReconnectDelaySeconds * multiplier, maxReconnectDelaySeconds)
    }

    init(autoInitializeCentral: Bool = true) {
        super.init()
        if autoInitializeCentral {
            centralManager = CBCentralManager(
                delegate: self,
                queue: nil,
                options: [
                    CBCentralManagerOptionShowPowerAlertKey: false,
                    CBCentralManagerOptionRestoreIdentifierKey: Self.restoreIdentifier
                ]
            )
        }
    }

    var pendingWriteCount: Int {
        queueLock.lock()
        defer { queueLock.unlock() }
        return pendingWrites.count
    }

    var lastQueuedCommand: BleCommand? {
        queueLock.lock()
        defer { queueLock.unlock() }
        return mostRecentQueuedCommand
    }

    // MARK: - Scanning

    func startScan(targetIdentifier: String? = nil, targetName: String? = nil) {
        onMain {
            guard let central = self.centralManager else {
                self.statusMessage = "Bluetooth manager unavailable"
                return
            }
            guard central.state == .poweredOn else {
                if let targetIdentifier {
                    self.targetIdentifier = targetIdentifier
                }
                if let targetName {
                    self.targetDeviceName = targetName
                }
                self.statusMessage = self.bluetoothStateDescription(central.state)
                return
            }

            if self.isScanning { return }
            self.targetIdentifier = targetIdentifier
            self.targetDeviceName = targetName
            self.discoveredDevices.removeAll()
            self.isScanning = true
            self.statusMessage = "Scanning for ESP32 beacons..."

            central.scanForPeripherals(
                withServices: nil,
                options: [CBCentralManagerScanOptionAllowDuplicatesKey: false]
            )

            self.scanStopWorkItem?.cancel()
            let work = DispatchWorkItem { [weak self] in
                self?.stopScan()
            }
            self.scanStopWorkItem = work
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.scanDurationSeconds, execute: work)
        }
    }

    func stopScan() {
        onMain {
            self.scanStopWorkItem?.cancel()
            self.scanStopWorkItem = nil
            if self.isScanning {
                self.centralManager?.stopScan()
                self.isScanning = false
                if !self.isConnected {
                    self.statusMessage = self.discoveredDevices.isEmpty
                        ? "Scan finished — no ESP32 found"
                        : "Tap a device below to connect"
                }
            }
        }
    }

    // MARK: - Connecting & Auto-Reconnect

    func connect(to device: DiscoveredBleDevice, enableAutoReconnect: Bool = true) {
        guard let peripheral = device.peripheral else { return }
        connect(peripheral: peripheral, enableAutoReconnect: enableAutoReconnect, resetReconnectAttempts: true)
    }

    func connect(
        peripheral: CBPeripheral,
        enableAutoReconnect: Bool = true,
        resetReconnectAttempts: Bool = true
    ) {
        onMain {
            self.stopScan()
            self.activePeripheral = peripheral
            self.writableCharacteristic = nil
            self.hasAttemptedFallbackServiceDiscovery = false
            peripheral.delegate = self
            self.autoReconnectEnabled = enableAutoReconnect
            self.targetIdentifier = peripheral.identifier.uuidString
            self.targetDeviceName = peripheral.name ?? Self.defaultDeviceName
            if resetReconnectAttempts {
                self.reconnectAttempt = 0
            }
            self.reconnectWorkItem?.cancel()
            self.reconnectWorkItem = nil

            self.connectionState = .connecting
            self.statusMessage = "Connecting to \(peripheral.name ?? Self.defaultDeviceName)..."
            self.centralManager?.connect(peripheral, options: nil)
        }
    }

    /// Reconnects to a saved CoreBluetooth peripheral UUID (or falls back to scanning for `ESP32_Command_Node`
    /// when migrating a profile whose saved address came from Android's hardware MAC format).
    @discardableResult
    func connectToSavedDevice(
        identifierOrMac: String,
        expectedName: String? = defaultDeviceName,
        resetReconnectAttempts: Bool = true
    ) -> Bool {
        let trimmed = identifierOrMac.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }

        let canAttemptNow = (centralManager?.state == .poweredOn)
        onMain {
            self.targetIdentifier = trimmed
            self.targetDeviceName = expectedName ?? Self.defaultDeviceName
            self.autoReconnectEnabled = true
            if resetReconnectAttempts {
                self.reconnectAttempt = 0
            }

            guard let central = self.centralManager, central.state == .poweredOn else {
                self.statusMessage = "Waiting for Bluetooth to power on..."
                return
            }

            if let uuid = UUID(uuidString: trimmed) {
                let known = central.retrievePeripherals(withIdentifiers: [uuid])
                if let peripheral = known.first {
                    self.connect(
                        peripheral: peripheral,
                        enableAutoReconnect: true,
                        resetReconnectAttempts: resetReconnectAttempts
                    )
                    return
                }
            }

            // Check already-connected peripherals exposing either supported Blink GATT service
            let connected = central.retrieveConnectedPeripherals(withServices: Self.supportedServiceUUIDs)
            if let peripheral = connected.first {
                self.connect(
                    peripheral: peripheral,
                    enableAutoReconnect: true,
                    resetReconnectAttempts: resetReconnectAttempts
                )
                return
            }

            self.startScan(targetIdentifier: trimmed, targetName: self.targetDeviceName)
        }
        return canAttemptNow
    }

    func disconnect() {
        queueLock.lock()
        pendingWrites.removeAll()
        activeWrite = nil
        mostRecentQueuedCommand = nil
        queueLock.unlock()

        onMain {
            self.autoReconnectEnabled = false
            self.reconnectAttempt = 0
            self.reconnectWorkItem?.cancel()
            self.reconnectWorkItem = nil
            self.stopScan()
            self.stopHeartbeat()

            if let peripheral = self.activePeripheral {
                self.centralManager?.cancelPeripheralConnection(peripheral)
            }
            self.activePeripheral = nil
            self.writableCharacteristic = nil
            self.hasAttemptedFallbackServiceDiscovery = false
            self.isConnected = false
            self.connectionState = .disconnected
            self.connectedDeviceName = nil
            self.connectedDeviceIdentifier = nil
            self.targetIdentifier = nil
            self.targetDeviceName = nil
            self.statusMessage = "Disconnected"
        }
    }

    // MARK: - LED Commands, Heartbeat & Write Queue

    func setLedOff() { queueWrite(.off) }
    func setLedBlink() { queueWrite(.blink) }
    func setLedSolidOn() { queueWrite(.solidOn) }
    func sendHeartbeat() { queueWrite(.heartbeat) }

    func queueWrite(_ command: BleCommand) {
        queueLock.lock()
        if pendingWrites.count >= Self.maxQueueSize {
            pendingWrites.removeFirst()
        }
        pendingWrites.append(PendingWrite(command: command, retriesRemaining: Self.maxWriteRetries))
        mostRecentQueuedCommand = command
        queueLock.unlock()

        flushWriteQueue()
    }

    func flushWriteQueue() {
        onMain {
            while self.isConnected,
                  let peripheral = self.activePeripheral,
                  let characteristic = self.writableCharacteristic {
                self.queueLock.lock()
                guard self.activeWrite == nil, !self.pendingWrites.isEmpty else {
                    self.queueLock.unlock()
                    return
                }
                let next = self.pendingWrites.removeFirst()
                self.activeWrite = next
                self.queueLock.unlock()

                let writeType: CBCharacteristicWriteType = characteristic.properties.contains(.write)
                    ? .withResponse
                    : .withoutResponse

                peripheral.writeValue(next.command.encodedData, for: characteristic, type: writeType)

                if writeType == .withoutResponse {
                    self.queueLock.lock()
                    self.activeWrite = nil
                    self.queueLock.unlock()
                    self.lastWriteSucceeded = true
                } else {
                    return
                }
            }
        }
    }

    func startHeartbeat() {
        onMain {
            self.heartbeatTimer?.invalidate()
            self.heartbeatTimer = nil
            guard self.isConnected else { return }
            self.heartbeatTimer = Timer.scheduledTimer(
                withTimeInterval: Self.heartbeatIntervalSeconds,
                repeats: true
            ) { [weak self] _ in
                guard let self, self.isConnected else { return }
                self.queueWrite(.heartbeat)
            }
        }
    }

    func stopHeartbeat() {
        onMain {
            self.heartbeatTimer?.invalidate()
            self.heartbeatTimer = nil
        }
    }

    // MARK: - Reconnect Scheduling

    private func scheduleReconnect() {
        onMain {
            guard self.autoReconnectEnabled else { return }
            guard self.reconnectAttempt < Self.maxReconnectAttempts else {
                self.statusMessage = "Auto-reconnect paused after \(Self.maxReconnectAttempts) attempts"
                return
            }

            self.reconnectAttempt += 1
            let delay = Self.calculateBackoffDelaySeconds(attempt: self.reconnectAttempt)
            self.connectionState = .connecting
            self.statusMessage = "Reconnecting (attempt \(self.reconnectAttempt)/\(Self.maxReconnectAttempts) in \(Int(delay))s)..."

            self.reconnectWorkItem?.cancel()
            let work = DispatchWorkItem { [weak self] in
                guard let self, self.autoReconnectEnabled, !self.isConnected else { return }
                if let peripheral = self.activePeripheral {
                    self.centralManager?.connect(peripheral, options: nil)
                } else if let id = self.targetIdentifier {
                    _ = self.connectToSavedDevice(
                        identifierOrMac: id,
                        expectedName: self.targetDeviceName,
                        resetReconnectAttempts: false
                    )
                }
            }
            self.reconnectWorkItem = work
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
        }
    }

    private func onMain(_ work: @escaping () -> Void) {
        if Thread.isMainThread {
            work()
        } else {
            DispatchQueue.main.async(execute: work)
        }
    }

    private func updateStatus(_ text: String) {
        onMain {
            self.statusMessage = text
        }
    }

    private func bluetoothStateDescription(_ state: CBManagerState) -> String {
        switch state {
        case .poweredOn: return "Bluetooth Ready"
        case .poweredOff: return "Bluetooth is powered off — turn on Bluetooth to connect"
        case .unauthorized: return "Bluetooth permission denied in Settings"
        case .unsupported: return "Bluetooth LE not supported on this device (Simulator)"
        case .resetting: return "Bluetooth is resetting..."
        case .unknown: return "Initializing Bluetooth..."
        @unknown default: return "Bluetooth unavailable"
        }
    }
}

// MARK: - CBCentralManagerDelegate

extension BleManager: CBCentralManagerDelegate {

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        onMain {
            self.bluetoothState = central.state
            if central.state == .poweredOn {
                // Mirror Android BluetoothStateReceiver: auto-reconnect whenever Bluetooth toggles back on
                let isFanSession = TokenManager.shared.isLoggedIn()
                    && TokenManager.shared.getRole() == UserRole.fan.rawValue
                let fallbackSaved = isFanSession ? TokenManager.shared.getSavedEsp32Identifier() : nil
                if let saved = (self.autoReconnectEnabled ? self.targetIdentifier : nil) ?? fallbackSaved,
                   !self.isConnected {
                    let savedName = self.targetDeviceName ?? TokenManager.shared.getSavedEsp32Name()
                    _ = self.connectToSavedDevice(identifierOrMac: saved, expectedName: savedName)
                } else if !self.isConnected {
                    self.statusMessage = "Bluetooth ready — scan to pair your ESP32"
                }
            } else {
                self.queueLock.lock()
                if let active = self.activeWrite {
                    self.pendingWrites.insert(active, at: 0)
                    self.activeWrite = nil
                }
                self.queueLock.unlock()

                self.scanStopWorkItem?.cancel()
                self.scanStopWorkItem = nil
                self.reconnectWorkItem?.cancel()
                self.reconnectWorkItem = nil
                self.stopHeartbeat()
                self.writableCharacteristic = nil
                self.isConnected = false
                self.connectionState = .disconnected
                self.isScanning = false
                self.statusMessage = self.bluetoothStateDescription(central.state)
            }
        }
    }

    func centralManager(_ central: CBCentralManager, willRestoreState dict: [String: Any]) {
        onMain {
            if let restored = dict[CBCentralManagerRestoredStatePeripheralsKey] as? [CBPeripheral],
               let peripheral = restored.first {
                self.activePeripheral = peripheral
                peripheral.delegate = self
                self.autoReconnectEnabled = true
                self.targetIdentifier = peripheral.identifier.uuidString
                self.targetDeviceName = peripheral.name ?? Self.defaultDeviceName
                if peripheral.state == .connected {
                    self.isConnected = true
                    self.connectionState = .connected
                    self.connectedDeviceName = peripheral.name ?? Self.defaultDeviceName
                    self.connectedDeviceIdentifier = peripheral.identifier.uuidString
                    self.statusMessage = "Connected to \(self.connectedDeviceName ?? Self.defaultDeviceName)"
                    self.startHeartbeat()
                    peripheral.discoverServices(Self.supportedServiceUUIDs)
                }
            }
        }
    }

    /// Returns true if an advertised peripheral matches ESP32_Command_Node or either Blink GATT service UUID.
    static func matchesBlinkPeripheral(
        name: String?,
        advertisedServiceUUIDs: [CBUUID]?,
        targetIdentifier: String? = nil,
        peripheralIdentifier: UUID? = nil,
        targetName: String? = nil
    ) -> Bool {
        if let targetIdentifier, let peripheralIdentifier,
           targetIdentifier.caseInsensitiveCompare(peripheralIdentifier.uuidString) == .orderedSame {
            return true
        }
        if let advertisedServiceUUIDs,
           advertisedServiceUUIDs.contains(where: { Self.supportedServiceUUIDs.contains($0) }) {
            return true
        }
        if let name {
            if name.caseInsensitiveCompare(Self.defaultDeviceName) == .orderedSame {
                return true
            }
            if let targetName, name.caseInsensitiveCompare(targetName) == .orderedSame {
                return true
            }
            let lower = name.lowercased()
            if lower.contains("esp32") || lower.contains("blink") {
                return true
            }
        }
        return false
    }

    func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        let advertisedName = peripheral.name
            ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String)
        let name = advertisedName ?? "Unknown BLE Device"
        let advertisedServices = advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID]

        let item = DiscoveredBleDevice(
            id: peripheral.identifier,
            name: name,
            rssi: RSSI.intValue,
            peripheral: peripheral
        )

        onMain {
            let isBlinkNode = Self.matchesBlinkPeripheral(
                name: advertisedName,
                advertisedServiceUUIDs: advertisedServices,
                targetIdentifier: self.targetIdentifier,
                peripheralIdentifier: peripheral.identifier,
                targetName: self.targetDeviceName
            )
            if !self.filterEsp32Only || isBlinkNode {
                if let idx = self.discoveredDevices.firstIndex(where: { $0.id == item.id }) {
                    self.discoveredDevices[idx] = item
                } else {
                    self.discoveredDevices.append(item)
                }
            }

            let matchesId = self.targetIdentifier?.caseInsensitiveCompare(peripheral.identifier.uuidString) == .orderedSame
            let matchesName = self.targetDeviceName.map { name.caseInsensitiveCompare($0) == .orderedSame } ?? false
            let alreadyConnecting = self.activePeripheral?.identifier == peripheral.identifier
                && (peripheral.state == .connecting || peripheral.state == .connected)
            if self.autoReconnectEnabled && (matchesId || matchesName) && !alreadyConnecting {
                self.connect(peripheral: peripheral, enableAutoReconnect: true, resetReconnectAttempts: false)
            }
        }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        onMain {
            self.isConnected = true
            self.connectionState = .connected
            self.reconnectAttempt = 0
            self.hasAttemptedFallbackServiceDiscovery = false
            self.connectedDeviceName = peripheral.name ?? Self.defaultDeviceName
            self.connectedDeviceIdentifier = peripheral.identifier.uuidString
            self.statusMessage = "Connected to \(self.connectedDeviceName ?? Self.defaultDeviceName)"
            self.startHeartbeat()
            peripheral.discoverServices(Self.supportedServiceUUIDs)
        }
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        onMain {
            self.isConnected = false
            self.connectionState = .disconnected
            self.writableCharacteristic = nil
            self.statusMessage = "Connection failed: \(error?.localizedDescription ?? "Unknown error")"
            self.scheduleReconnect()
        }
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        queueLock.lock()
        if let active = activeWrite {
            pendingWrites.insert(active, at: 0)
            activeWrite = nil
        }
        queueLock.unlock()

        onMain {
            self.stopHeartbeat()
            self.isConnected = false
            self.connectionState = .disconnected
            self.writableCharacteristic = nil
            self.statusMessage = "Disconnected from \(peripheral.name ?? Self.defaultDeviceName)"
            self.scheduleReconnect()
        }
    }
}

// MARK: - CBPeripheralDelegate

extension BleManager: CBPeripheralDelegate {

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard peripheral == activePeripheral, error == nil else { return }
        let services = peripheral.services ?? []

        if let preferredService = services.first(where: { Self.supportedServiceUUIDs.contains($0.uuid) }) {
            peripheral.discoverCharacteristics(nil, for: preferredService)
            return
        }

        if !hasAttemptedFallbackServiceDiscovery {
            hasAttemptedFallbackServiceDiscovery = true
            peripheral.discoverServices(nil)
            return
        }

        for service in services {
            peripheral.discoverCharacteristics(nil, for: service)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard peripheral == activePeripheral, error == nil, let characteristics = service.characteristics else { return }
        for characteristic in characteristics {
            let isWritable = characteristic.properties.contains(.write) || characteristic.properties.contains(.writeWithoutResponse)
            guard isWritable else { continue }

            // Prefer exact firmware characteristic (FFE1 or 19B10001), else auto-select first writable characteristic
            let isPreferred = Self.supportedCharacteristicUUIDs.contains(characteristic.uuid)
            if isPreferred || writableCharacteristic == nil {
                writableCharacteristic = characteristic
                if isPreferred {
                    break
                }
            }
        }
        if writableCharacteristic != nil {
            flushWriteQueue()
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        queueLock.lock()
        let finished = activeWrite
        activeWrite = nil

        if error != nil, var retry = finished, retry.retriesRemaining > 0 {
            retry.retriesRemaining -= 1
            pendingWrites.insert(retry, at: 0)
            queueLock.unlock()
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.writeRetryDelaySeconds) { [weak self] in
                self?.flushWriteQueue()
            }
            return
        }
        queueLock.unlock()

        onMain {
            self.lastWriteSucceeded = (error == nil)
            self.flushWriteQueue()
        }
    }
}
