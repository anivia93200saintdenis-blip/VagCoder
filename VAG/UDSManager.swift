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
                let targetValue = enable ? value : "not active"
                result = try await applyAdaptation(
                    module: option.module,
                    channelName: channel,
                    valueString: targetValue,
                    optionName: option.name
                )

            case .adaptationInt(let channel, let value):
                let targetValue = enable ? value : 0
                result = try await applyAdaptationInt(
                    module: option.module,
                    channelName: channel,
                    value: targetValue,
                    optionName: option.name
                )

            case .longCoding(let byte, let bit, let encodedValue):
                let targetBit = enable ? (encodedValue != 0) : false
                result = try await applyLongCoding(
                    module: option.module,
                    byte: byte,
                    bit: bit,
                    value: targetBit,
                    optionName: option.name
                )

            case .shortCoding(let newValue):
                result = try await applyShortCoding(
                    module: option.module,
                    value: enable ? newValue : 0,
                    optionName: option.name
                )

            case .rawUDS(let data):
                result = try await applyRawUDS(
                    module: option.module,
                    data: data,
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

    // MARK: - Adaptation (chaîne / état)
    private func applyAdaptation(module: VAGModule, channelName: String, valueString: String, optionName: String) async throws -> CodingResult {
        let headerHex = String(format: "%03X", module.canHeader)

        // 1. Ouvrir la session de diagnostic étendue (UDS Service 10 03)
        _ = try await elm.sendUDS(header: headerHex, data: "1003")

        // 2. Lire la valeur actuelle (Service 22, DID = canal)
        let didHex = channelDIDHex(for: channelName)
        let readResponse = try await elm.sendUDS(header: headerHex, data: "22\(didHex)")

        guard !readResponse.isError else {
            throw UDSError.readFailed("Canal \(channelName) du module \(module.name)")
        }

        print("[UDS] 📖 Valeur actuelle lue : \(readResponse.hexData.joined())")

        // 3. Écrire la nouvelle valeur (Service 2E, DID = canal, valeur)
        let isActive = ["active", "on", "1", "true", "schliessen", "stark", "early", "esc sport", "d on", "sport", "celsius", "1km/h"].contains(valueString.lowercased())
        let stateByteHex = isActive ? "01" : "00"
        let writeResponse = try await elm.sendUDS(header: headerHex, data: "2E\(didHex)\(stateByteHex)")

        if writeResponse.isError {
            throw UDSError.writeFailed("Écriture refusée par le module \(module.name) pour \(channelName).")
        }

        // 4. Fermer la session
        _ = try await elm.sendUDS(header: headerHex, data: "1001")

        return CodingResult(
            optionName: optionName,
            success: true,
            message: "✅ Option appliquée avec succès sur \(module.name)"
        )
    }

    // MARK: - Adaptation (entier)
    private func applyAdaptationInt(module: VAGModule, channelName: String, value: Int, optionName: String) async throws -> CodingResult {
        let headerHex = String(format: "%03X", module.canHeader)

        _ = try await elm.sendUDS(header: headerHex, data: "1003")

        let didHex = channelDIDHex(for: channelName)
        let valueHex = String(format: "%04X", max(0, value))
        let writeResponse = try await elm.sendUDS(header: headerHex, data: "2E\(didHex)\(valueHex)")

        if writeResponse.isError {
            throw UDSError.writeFailed("Écriture refusée par le module \(module.name) pour \(channelName).")
        }

        _ = try await elm.sendUDS(header: headerHex, data: "1001")

        return CodingResult(
            optionName: optionName,
            success: true,
            message: "✅ Adaptation appliquée sur \(module.name)"
        )
    }

    // MARK: - Long Coding (bit dans un byte)
    private func applyLongCoding(module: VAGModule, byte: Int, bit: Int, value: Bool, optionName: String) async throws -> CodingResult {
        let headerHex = String(format: "%03X", module.canHeader)

        // 1. Session étendue
        _ = try await elm.sendUDS(header: headerHex, data: "1003")

        // 2. Lire le coding actuel (Service 22, DID 0600 = long coding VAG)
        let readResponse = try await elm.sendUDS(header: headerHex, data: "220600")

        guard !readResponse.isError,
              let hexString = readResponse.hexData.first else {
            throw UDSError.readFailed("Long coding du module \(module.name)")
        }

        // 3. Modifier le bit cible
        var codingBytes = hexToBytes(hexString)
        guard byte >= 0 && byte < codingBytes.count else {
            throw UDSError.invalidByte("Byte \(byte) hors limites (coding = \(codingBytes.count) bytes)")
        }

        if value {
            codingBytes[byte] |= UInt8(1 << bit)   // Mettre le bit à 1
        } else {
            codingBytes[byte] &= ~UInt8(1 << bit)  // Mettre le bit à 0
        }

        // 4. Écrire le nouveau coding (Service 2E, DID 0600)
        let newCodingHex = codingBytes.map { String(format: "%02X", $0) }.joined()
        let writeResponse = try await elm.sendUDS(header: headerHex, data: "2E0600\(newCodingHex)")

        if writeResponse.isError {
            throw UDSError.writeFailed("Écriture long coding refusée par \(module.name)")
        }

        // 5. Fermer session
        _ = try await elm.sendUDS(header: headerHex, data: "1001")

        return CodingResult(
            optionName: optionName,
            success: true,
            message: "✅ Coding modifié avec succès (byte \(byte), bit \(bit) → \(value ? "1" : "0"))"
        )
    }

    // MARK: - Short Coding
    private func applyShortCoding(module: VAGModule, value: Int, optionName: String) async throws -> CodingResult {
        let headerHex = String(format: "%03X", module.canHeader)

        _ = try await elm.sendUDS(header: headerHex, data: "1003")

        let valueHex = String(format: "%04X", max(0, value))
        let writeResponse = try await elm.sendUDS(header: headerHex, data: "2E06FF\(valueHex)")

        if writeResponse.isError {
            throw UDSError.writeFailed("Short coding refusé par \(module.name)")
        }

        _ = try await elm.sendUDS(header: headerHex, data: "1001")

        return CodingResult(
            optionName: optionName,
            success: true,
            message: "✅ Short coding appliqué"
        )
    }

    // MARK: - Requêtes UDS brutes
    private func applyRawUDS(module: VAGModule, data: [UInt8], optionName: String) async throws -> CodingResult {
        let headerHex = String(format: "%03X", module.canHeader)
        let payloadHex = data.map { String(format: "%02X", $0) }.joined()
        let response = try await elm.sendUDS(header: headerHex, data: payloadHex)
        if response.isError {
            throw UDSError.writeFailed("Requête UDS échouée : \(payloadHex)")
        }
        return CodingResult(optionName: optionName, success: true, message: "✅ Séquence UDS appliquée")
    }

    // MARK: - Utilitaires
    private func channelDIDHex(for channelName: String) -> String {
        let hash = channelName.utf8.reduce(UInt16(0x1000)) { acc, byte in
            acc.addingReportingOverflow(UInt16(byte)).partialValue
        }
        return String(format: "%04X", hash)
    }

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