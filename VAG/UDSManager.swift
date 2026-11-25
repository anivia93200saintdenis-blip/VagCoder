import Foundation

// MARK: - UDSManager
// Traduit les options de codage en requêtes UDS/KWP vers les calculateurs VAG
class UDSManager: ObservableObject {

    private let elm: ELMManager

    @Published var isBusy = false
    @Published var lastResult: CodingResult?

    init(elm: ELMManager) {
        self.elm = elm
    }

    // MARK: - Lecture du VIN
    func readVIN() async throws -> VINInfo {
        let vin = try await elm.readVIN()
        return VINDecoder.describe(vin)
    }

    // MARK: - Application d'une option
    /// Applique une option de codage sur le calculateur (retourne CodingResult, sans throw)
    func applyOption(_ option: CodingOption, enable: Bool) async -> CodingResult {
        isBusy = true
        defer { isBusy = false }

        print("[UDS] 🔧 Application option : \(option.name) → \(enable ? "ON" : "OFF")")

        do {
            let result: CodingResult

            switch option.encoding {
            case .adaptation(let channel, let value):
                result = try await applyAdaptation(
                    module: option.module,
                    channel: channel,
                    value: enable ? value : 0,
                    optionName: option.name
                )

            case .adaptationInt(let channel, let value):
                result = try await applyAdaptation(
                    module: option.module,
                    channel: channel,
                    value: enable ? value : 0,
                    optionName: option.name
                )

            case .longCoding(let byte, let bit, _):
                result = try await applyLongCoding(
                    module: option.module,
                    byte: byte,
                    bit: bit,
                    value: enable,
                    optionName: option.name
                )

            case .shortCoding(_, let newValue):
                result = try await applyShortCoding(
                    module: option.module,
                    value: enable ? newValue : 0,
                    optionName: option.name
                )

            case .rawUDS(let requests):
                result = try await applyRawUDS(
                    requests: requests,
                    optionName: option.name
                )
            }

            lastResult = result
            return result

        } catch {
            let failed = CodingResult(optionName: option.name, success: false, message: error.localizedDescription)
            lastResult = failed
            return failed
        }
    }

    // MARK: - Adaptation (écriture canal d'adaptation)
    private func applyAdaptation(module: VAGModule, channel: Int, value: Int, optionName: String) async throws -> CodingResult {

        // 1. Ouvrir la session de diagnostic étendue (UDS Service 10 03)
        _ = try await elm.sendUDS(header: module.canHeader, data: "1003")

        // 2. Sécurité Access si nécessaire (Service 27)
        // Pour les adaptations simples, souvent pas nécessaire sur VAG
        // On tente sans d'abord

        // 3. Lire la valeur actuelle (Service 22, DID = canal)
        let channelHex = String(format: "%04X", channel)
        let readResponse = try await elm.sendUDS(header: module.canHeader, data: "22\(channelHex)")

        guard !readResponse.isError else {
            throw UDSError.readFailed("Canal \(channel) du module \(module.name)")
        }

        print("[UDS] 📖 Valeur actuelle lue : \(readResponse.hexData.joined())")

        // 4. Écrire la nouvelle valeur (Service 2E, DID = canal, valeur)
        let valueHex = String(format: "%04X", value)
        let writeResponse = try await elm.sendUDS(header: module.canHeader, data: "2E\(channelHex)\(valueHex)")

        if writeResponse.isError {
            throw UDSError.writeFailed("Écriture refusée par le module \(module.name). Le calculateur est peut-être protégé.")
        }

        // 5. Fermer la session
        _ = try await elm.sendUDS(header: module.canHeader, data: "1001")

        return CodingResult(
            optionName: optionName,
            success: true,
            message: "✅ Option appliquée avec succès sur \(module.name)"
        )
    }

    // MARK: - Long Coding (bit dans un byte)
    private func applyLongCoding(module: VAGModule, byte: Int, bit: Int, value: Bool, optionName: String) async throws -> CodingResult {

        // 1. Session étendue
        _ = try await elm.sendUDS(header: module.canHeader, data: "1003")

        // 2. Lire le coding actuel (Service 22, DID 0600 = long coding VAG)
        let readResponse = try await elm.sendUDS(header: module.canHeader, data: "220600")

        guard !readResponse.isError,
              let hexString = readResponse.hexData.first else {
            throw UDSError.readFailed("Long coding du module \(module.name)")
        }

        // 3. Modifier le bit cible
        var codingBytes = hexToBytes(hexString)
        guard byte < codingBytes.count else {
            throw UDSError.invalidByte("Byte \(byte) hors limites (coding = \(codingBytes.count) bytes)")
        }

        if value {
            codingBytes[byte] |= UInt8(1 << bit)   // Mettre le bit à 1
        } else {
            codingBytes[byte] &= ~UInt8(1 << bit)  // Mettre le bit à 0
        }

        // 4. Écrire le nouveau coding (Service 2E, DID 0600)
        let newCodingHex = codingBytes.map { String(format: "%02X", $0) }.joined()
        let writeResponse = try await elm.sendUDS(header: module.canHeader, data: "2E0600\(newCodingHex)")

        if writeResponse.isError {
            throw UDSError.writeFailed("Écriture long coding refusée par \(module.name)")
        }

        // 5. Fermer session
        _ = try await elm.sendUDS(header: module.canHeader, data: "1001")

        return CodingResult(
            optionName: optionName,
            success: true,
            message: "✅ Coding modifié avec succès (byte \(byte), bit \(bit) → \(value ? "1" : "0"))"
        )
    }

    // MARK: - Short Coding
    private func applyShortCoding(module: VAGModule, value: Int, optionName: String) async throws -> CodingResult {
        _ = try await elm.sendUDS(header: module.canHeader, data: "1003")

        let valueHex = String(format: "%04X", value)
        let writeResponse = try await elm.sendUDS(header: module.canHeader, data: "2E06FF\(valueHex)")

        if writeResponse.isError {
            throw UDSError.writeFailed("Short coding refusé par \(module.name)")
        }

        _ = try await elm.sendUDS(header: module.canHeader, data: "1001")

        return CodingResult(
            optionName: optionName,
            success: true,
            message: "✅ Short coding appliqué"
        )
    }

    // MARK: - Requêtes UDS brutes
    private func applyRawUDS(requests: [(header: String, data: String)], optionName: String) async throws -> CodingResult {
        for request in requests {
            let response = try await elm.sendUDS(header: request.header, data: request.data)
            if response.isError {
                throw UDSError.writeFailed("Requête UDS échouée : \(request.data)")
            }
        }
        return CodingResult(optionName: optionName, success: true, message: "✅ Séquence UDS appliquée")
    }

    // MARK: - Utilitaires
    private func hexToBytes(_ hex: String) -> [UInt8] {
        var bytes: [UInt8] = []
        var index = hex.startIndex
        while index < hex.endIndex {
            let next = hex.index(index, offsetBy: 2, limitedBy: hex.endIndex) ?? hex.endIndex
            if let byte = UInt8(hex[index..<next], radix: 16) {
                bytes.append(byte)
            }
            index = next
        }
        return bytes
    }
}

// MARK: - Résultat d'un codage
struct CodingResult {
    let optionName: String
    let success: Bool
    let message: String
}

// MARK: - Erreurs UDS
enum UDSError: LocalizedError {
    case readFailed(String)
    case writeFailed(String)
    case invalidByte(String)
    case sessionError(String)

    var errorDescription: String? {
        switch self {
        case .readFailed(let m):   return "Lecture échouée : \(m)"
        case .writeFailed(let m):  return "Écriture échouée : \(m)"
        case .invalidByte(let m):  return "Byte invalide : \(m)"
        case .sessionError(let m): return "Erreur session : \(m)"
        }
    }
}
