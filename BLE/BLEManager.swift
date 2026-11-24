import CoreBluetooth
import Combine

// MARK: - États de connexion BLE
enum BLEState {
    case unknown
    case scanning
    case connecting
    case connected
    case disconnected
    case error(String)
}

// MARK: - BLEManager
// Gère la connexion Bluetooth Low Energy avec l'adaptateur OBD2 (ex: MacLean BLE)
class BLEManager: NSObject, ObservableObject {

    // --- Publié vers l'interface ---
    @Published var state: BLEState = .unknown
    @Published var discoveredDevices: [CBPeripheral] = []
    @Published var connectedPeripheral: CBPeripheral?
    @Published var receivedData: String = ""

    // --- CoreBluetooth ---
    private var centralManager: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var writeCharacteristic: CBCharacteristic?
    private var notifyCharacteristic: CBCharacteristic?

    // --- UUIDs courants pour adaptateurs ELM327 BLE ---
    // La plupart des clones ELM327 BLE utilisent ces UUIDs (service FFE0, caractéristique FFE1)
    // Si ton MacLean utilise des UUIDs différents, modifie-les ici.
    private let serviceUUID = CBUUID(string: "FFE0")
    private let characteristicUUID = CBUUID(string: "FFE1")

    // --- Buffer de réception ---
    private var receiveBuffer = ""

    // --- Callback quand une réponse complète est reçue ---
    var onResponse: ((String) -> Void)?

    // MARK: - Init
    override init() {
        super.init()
        centralManager = CBCentralManager(delegate: self, queue: .main)
    }

    // MARK: - Scan
    /// Lance le scan des appareils BLE à proximité
    func startScan() {
        guard centralManager.state == .poweredOn else { return }
        discoveredDevices.removeAll()
        state = .scanning
        // On scanne sans filtre UUID pour trouver tous les appareils BLE
        // (certains clones ELM327 n'annoncent pas leur UUID de service)
        centralManager.scanForPeripherals(withServices: nil, options: [
            CBCentralManagerScanOptionAllowDuplicatesKey: false
        ])
    }

    /// Arrête le scan
    func stopScan() {
        centralManager.stopScan()
    }

    // MARK: - Connexion
    /// Se connecte à un périphérique découvert
    func connect(to peripheral: CBPeripheral) {
        self.peripheral = peripheral
        state = .connecting
        centralManager.stopScan()
        centralManager.connect(peripheral, options: nil)
    }

    /// Déconnecte le périphérique actuel
    func disconnect() {
        guard let peripheral = peripheral else { return }
        centralManager.cancelPeripheralConnection(peripheral)
    }

    // MARK: - Envoi de commande
    /// Envoie une commande AT ou OBD à l'adaptateur
    func sendCommand(_ command: String) {
        guard let characteristic = writeCharacteristic,
              let peripheral = peripheral,
              peripheral.state == .connected else {
            print("[BLE] ❌ Impossible d'envoyer : non connecté")
            return
        }

        // Les commandes ELM327 se terminent par \r
        let fullCommand = command + "\r"
        guard let data = fullCommand.data(using: .utf8) else { return }

        print("[BLE] ➡️ Envoi : \(command)")

        // On choisit le type d'écriture selon ce que supporte la caractéristique
        let writeType: CBCharacteristicWriteType = characteristic.properties.contains(.writeWithoutResponse)
            ? .withoutResponse
            : .withResponse

        peripheral.writeValue(data, for: characteristic, type: writeType)
    }
}

// MARK: - CBCentralManagerDelegate
extension BLEManager: CBCentralManagerDelegate {

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            print("[BLE] ✅ Bluetooth activé")
            state = .disconnected
        case .poweredOff:
            state = .error("Bluetooth désactivé. Active-le dans les réglages.")
        case .unauthorized:
            state = .error("Accès Bluetooth refusé. Autorise-le dans Réglages > Confidentialité.")
        case .unsupported:
            state = .error("Cet appareil ne supporte pas le Bluetooth LE.")
        default:
            state = .unknown
        }
    }

    func centralManager(_ central: CBCentralManager,
                        didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any],
                        rssi RSSI: NSNumber) {
        // On filtre les appareils sans nom (peu utiles)
        guard let name = peripheral.name, !name.isEmpty else { return }

        // On évite les doublons
        if !discoveredDevices.contains(where: { $0.identifier == peripheral.identifier }) {
            print("[BLE] 📡 Trouvé : \(name) (RSSI: \(RSSI))")
            discoveredDevices.append(peripheral)
        }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        print("[BLE] ✅ Connecté à \(peripheral.name ?? "inconnu")")
        self.connectedPeripheral = peripheral
        peripheral.delegate = self
        // On découvre les services disponibles
        peripheral.discoverServices([serviceUUID])
        state = .connected
    }

    func centralManager(_ central: CBCentralManager,
                        didFailToConnect peripheral: CBPeripheral,
                        error: Error?) {
        state = .error("Échec de connexion : \(error?.localizedDescription ?? "inconnu")")
    }

    func centralManager(_ central: CBCentralManager,
                        didDisconnectPeripheral peripheral: CBPeripheral,
                        error: Error?) {
        print("[BLE] ⚠️ Déconnecté")
        self.connectedPeripheral = nil
        self.writeCharacteristic = nil
        self.notifyCharacteristic = nil
        state = .disconnected
    }
}

// MARK: - CBPeripheralDelegate
extension BLEManager: CBPeripheralDelegate {

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard error == nil else {
            state = .error("Erreur découverte services : \(error!.localizedDescription)")
            return
        }

        for service in peripheral.services ?? [] {
            print("[BLE] 🔍 Service trouvé : \(service.uuid)")
            peripheral.discoverCharacteristics([characteristicUUID], for: service)

            // Fallback : si le service n'est pas FFE0, on tente avec tous les services
            if service.uuid != serviceUUID {
                peripheral.discoverCharacteristics(nil, for: service)
            }
        }
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didDiscoverCharacteristicsFor service: CBService,
                    error: Error?) {
        guard error == nil else { return }

        for characteristic in service.characteristics ?? [] {
            print("[BLE] 📋 Caractéristique : \(characteristic.uuid) | Propriétés : \(characteristic.properties)")

            // On configure la caractéristique pour écriture et notification
            if characteristic.properties.contains(.notify) || characteristic.properties.contains(.indicate) {
                peripheral.setNotifyValue(true, for: characteristic)
                notifyCharacteristic = characteristic
                print("[BLE] 🔔 Notifications activées sur \(characteristic.uuid)")
            }

            if characteristic.properties.contains(.write) || characteristic.properties.contains(.writeWithoutResponse) {
                writeCharacteristic = characteristic
                print("[BLE] ✏️ Caractéristique d'écriture : \(characteristic.uuid)")
            }
        }
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didUpdateValueFor characteristic: CBCharacteristic,
                    error: Error?) {
        guard error == nil,
              let data = characteristic.value,
              let text = String(data: data, encoding: .utf8) else { return }

        // On accumule les données dans le buffer (les réponses arrivent souvent en plusieurs morceaux)
        receiveBuffer += text
        print("[BLE] ⬅️ Reçu brut : \(text.replacingOccurrences(of: "\r", with: "\\r").replacingOccurrences(of: "\n", with: "\\n"))")

        // Une réponse ELM327 complète se termine par ">" (prompt)
        if receiveBuffer.contains(">") {
            let fullResponse = receiveBuffer
                .trimmingCharacters(in: .whitespacesAndNewlines)
            receiveBuffer = ""

            print("[BLE] ✅ Réponse complète : \(fullResponse)")

            DispatchQueue.main.async {
                self.receivedData = fullResponse
                self.onResponse?(fullResponse)
            }
        }
    }

    func peripheral(_ peripheral: CBPeripheral,
                    didWriteValueFor characteristic: CBCharacteristic,
                    error: Error?) {
        if let error = error {
            print("[BLE] ❌ Erreur écriture : \(error.localizedDescription)")
        }
    }
}
