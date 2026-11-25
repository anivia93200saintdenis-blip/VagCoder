import Foundation
import Combine

// MARK: - Réponse ELM327
struct ELMResponse {
    let raw: String          // Réponse brute
    let lines: [String]      // Lignes nettoyées
    let isOK: Bool           // Contient "OK"
    let isError: Bool        // Contient "ERROR" ou "?"
    let hexData: [String]    // Données hex extraites
}

// MARK: - ELMManager
// Gère la communication avec l'adaptateur ELM327 via AT commands
// Se base sur BLEManager pour l'envoi/réception
class ELMManager: ObservableObject {

    private let ble: BLEManager
    private var pendingCompletion: ((ELMResponse) -> Void)?
    private var timeoutTimer: Timer?

    @Published var isInitialized = false
    @Published var elmVersion = ""
    @Published var currentProtocol = ""

    // Délai d'attente pour une réponse (en secondes)
    private let timeout: TimeInterval = 35.0

    init(ble: BLEManager) {
        self.ble = ble
        // On écoute les réponses BLE
        self.ble.onResponse = { [weak self] response in
            self?.handleResponse(response)
        }
    }

    // MARK: - Initialisation ELM327
    /// Séquence d'initialisation à lancer après connexion BLE
    func initialize() async throws {
        isInitialized = false

        // 1. Reset complet
        _ = try await sendCommand("ATZ", waitSeconds: 35.0)

        // 2. Echo off (ne pas renvoyer les commandes)
        _ = try await sendCommand("ATE0")

        // 3. Affichage des espaces off (réponses plus compactes)
        _ = try await sendCommand("ATS0")

        // 4. Headers off (on n'a pas besoin des headers CAN pour le codage)
        _ = try await sendCommand("ATH0")

        // 5. Lignes supplémentaires off
        _ = try await sendCommand("ATL0")

        // 6. Protocole automatique (l'ELM327 détecte le protocole du véhicule)
        _ = try await sendCommand("ATSP0")

        // 7. Récupérer la version ELM
        let versionResponse = try await sendCommand("ATI")
        elmVersion = versionResponse.lines.first ?? "Inconnu"

        print("[ELM] ✅ Initialisé - Version : \(elmVersion)")
        isInitialized = true
    }

    // MARK: - Envoi de commandes
    /// Envoie une commande et attend la réponse
    @discardableResult
    func sendCommand(_ command: String, waitSeconds: TimeInterval? = nil) async throws -> ELMResponse {
        return try await withCheckedThrowingContinuation { continuation in
            // nonisolated(unsafe) pour éviter le warning Swift 6 sur mutation concurrente
            nonisolated(unsafe) var resumed = false

            self.pendingCompletion = { response in
                guard !resumed else { return }
                resumed = true
                self.timeoutTimer?.invalidate()
                continuation.resume(returning: response)
            }

            // Timer de timeout
            let wait = waitSeconds ?? self.timeout
            DispatchQueue.main.async {
                self.timeoutTimer = Timer.scheduledTimer(withTimeInterval: wait, repeats: false) { _ in
                    guard !resumed else { return }
                    resumed = true
                    self.pendingCompletion = nil
                    continuation.resume(throwing: ELMError.timeout(command))
                }
            }

            self.ble.sendCommand(command)
        }
    }

    // MARK: - Lecture VIN
    /// Lit le VIN du véhicule depuis le calculateur moteur
    func readVIN() async throws -> String {
        // Service 09, PID 02 = VIN
        let response = try await sendCommand("0902")

        // Le VIN arrive en plusieurs trames, on recolle les bytes
        let hex = response.hexData.joined()
        guard hex.count >= 34 else {
            throw ELMError.invalidResponse("VIN trop court : \(hex)")
        }

        // Les 3 premiers bytes sont le header (49 02 XX), le VIN commence après
        let vinHex = String(hex.dropFirst(6))
        let vin = hexToASCII(vinHex)

        print("[ELM] 🚗 VIN lu : \(vin)")
        return vin
    }

    // MARK: - Lecture/Écriture UDS (codage VAG)
    /// Envoie une requête UDS brute
    /// header : identifiant CAN du calculateur (ex: "7E0" pour le moteur)
    /// data   : bytes de la requête UDS en hex
    func sendUDS(header: String, data: String) async throws -> ELMResponse {
        // Configure le header CAN
        _ = try await sendCommand("ATSH \(header)")
        // Envoie la requête
        return try await sendCommand(data)
    }

    // MARK: - Traitement des réponses
    private func handleResponse(_ raw: String) {
        let response = parseResponse(raw)
        pendingCompletion?(response)
        pendingCompletion = nil
    }

    private func parseResponse(_ raw: String) -> ELMResponse {
        // Nettoyer la réponse
        let cleaned = raw
            .replacingOccurrences(of: ">", with: "")  // Prompt ELM
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let lines = cleaned
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let isOK = lines.contains { $0.uppercased() == "OK" }
        let isError = lines.contains { $0.uppercased().contains("ERROR") || $0 == "?" || $0.uppercased() == "NODATA" }

        // Extraire les données hex (lignes composées uniquement de hex et espaces)
        let hexData = lines.compactMap { line -> String? in
            let stripped = line.replacingOccurrences(of: " ", with: "")
            let isHex = stripped.allSatisfy { $0.isHexDigit }
            return isHex && !stripped.isEmpty ? stripped : nil
        }

        return ELMResponse(
            raw: raw,
            lines: lines,
            isOK: isOK,
            isError: isError,
            hexData: hexData
        )
    }

    // MARK: - Utilitaires
    private func hexToASCII(_ hex: String) -> String {
        var result = ""
        var index = hex.startIndex
        while index < hex.endIndex {
            let nextIndex = hex.index(index, offsetBy: 2, limitedBy: hex.endIndex) ?? hex.endIndex
            let byteStr = String(hex[index..<nextIndex])
            if let byte = UInt8(byteStr, radix: 16), byte > 0x1F, byte < 0x7F {
                result += String(UnicodeScalar(byte))
            }
            index = nextIndex
        }
        return result
    }
}

// MARK: - Erreurs ELM
enum ELMError: LocalizedError {
    case timeout(String)
    case invalidResponse(String)
    case notConnected
    case protocolError(String)

    var errorDescription: String? {
        switch self {
        case .timeout(let cmd):
            return "Délai dépassé pour la commande : \(cmd)"
        case .invalidResponse(let msg):
            return "Réponse invalide : \(msg)"
        case .notConnected:
            return "Adaptateur non connecté"
        case .protocolError(let msg):
            return "Erreur protocole : \(msg)"
        }
    }
}
