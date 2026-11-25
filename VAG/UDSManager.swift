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

    // MARK: - État de lecture & scan calculateurs
struct ModuleScanResult: Identifiable {
let id: String
let module: VAGModule
let reachable: Bool
let rawSummary: String
}

struct OptionReadState {
let reachable: Bool
let rawHex: String?
let inferredChoiceIndex: Int?
let statusMessage: String
}

@Published var scannedModules: [String: ModuleScanResult] = [:]
@Published var isScanning = false

func scanModules(_ modules: [VAGModule]) async -> [ModuleScanResult] {
isScanning = true
defer { isScanning = false }
var results: [ModuleScanResult] = []
for mod in modules {
    let headerHex = String(format: "%03X", mod.canHeader)
    do {
        let resp = try await elm.sendUDS(header: headerHex, data: "1003")
        let ok = !resp.isError && !resp.hexData.isEmpty
        let summary = resp.hexData.joined(separator: " ").isEmpty ? resp.raw.replacingOccurrences(of: "\r", with: " ") : resp.hexData.joined(separator: " ")
        let item = ModuleScanResult(id: mod.address, module: mod, reachable: ok, rawSummary: summary)
        scannedModules[mod.address] = item
        results.append(item)
    } catch {
        let item = ModuleScanResult(id: mod.address, module: mod, reachable: false, rawSummary: error.localizedDescription)
        scannedModules[mod.address] = item
        results.append(item)
    }
}
return results
}

func readOptionState(for option: CodingOption) async -> OptionReadState {
let headerHex = String(format: "%03X", option.module.canHeader)
do {
    _ = try await elm.sendUDS(header: headerHex, data: "1003")
    let didHex: String
    switch option.encoding {
    case .longCoding:
        didHex = "220600"
    case .adaptation(let channel, _), .adaptationInt(let channel, _):
        didHex = "22\(channelDIDHex(for: channel))"
    case .shortCoding:
        didHex = "2206FF"
    case .choices:
        didHex = "22\(channelDIDHex(for: option.module.name))"

    case .choices:
        didHex = "22\(channelDIDHex(for: option.module.name))"

    case .rawUDS(let bytes):
        let hex = bytes.map { String(format: "%02X", $0) }.joined()
        let r = try await elm.sendUDS(header: headerHex, data: hex)
        return OptionReadState(reachable: !r.isError, rawHex: r.hexData.first, inferredChoiceIndex: nil, statusMessage: r.isError ? "Réponse erreur (\(r.raw))" : "Réponse lue : \(r.hexData.joined())")
    }
    let resp = try await elm.sendUDS(header: headerHex, data: didHex)
    if resp.isError || resp.hexData.isEmpty {
        return OptionReadState(reachable: false, rawHex: resp.hexData.first, inferredChoiceIndex: nil, statusMessage: "Lecture non confirmée : \(resp.raw.replacingOccurrences(of: "\r", with: " "))")
    }
    let joined = resp.hexData.joined()
    return OptionReadState(reachable: true, rawHex: joined, inferredChoiceIndex: nil, statusMessage: "Valeur lue : \(joined)")
} catch {
    return OptionReadState(reachable: false, rawHex: nil, inferredChoiceIndex: nil, statusMessage: "Erreur lecture : \(error.localizedDescription)")
}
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

            case .choices(let list):
                let first = list.first ?? CodingChoice(id: "off", label: "Désactivé", rawValueHex: "00", stringValue: "not active")
                result = try await applyChoice(option, choice: first)

            case .choices(let list):
                let first = list.first ?? CodingChoice(id: "off", label: "Désactivé", rawValueHex: "00", stringValue: "not active")
                result = try await applyChoice(option, choice: first)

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

func applyChoice(_ option: CodingOption, choice: CodingChoice) async -> CodingResult {
    isBusy = true
    defer { isBusy = false }
    let headerHex = String(format: "%03X", option.module.canHeader)
    let didHex = "22\(channelDIDHex(for: option.module.name))"
    do {
        _ = try await elm.sendUDS(header: headerHex, data: "1003")
        let readResp = try await elm.sendUDS(header: headerHex, data: didHex)
        guard !readResp.isError else {
            throw UDSError.readFailed("Lecture préalable refusée sur \(option.module.name)")
        }
        let writeResp = try await elm.sendUDS(header: headerHex, data: "2E\(didHex)\(choice.rawValueHex)")
        if writeResp.isError {
            throw UDSError.writeFailed("Écriture du choix '\(choice.label)' refusée par \(option.module.name)")
        }
        _ = try await elm.sendUDS(header: headerHex, data: "1001")
        let res = CodingResult(optionName: option.name, success: true, message: "✅ \(choice.label) appliqué sur \(option.module.name)")
        lastResult = res
        return res
    } catch {
        let res = CodingResult(optionName: option.name, success: false, message: error.localizedDescription)
        lastResult = res
        return res
    }
}
func applyChoice(_ option: CodingOption, choice: CodingChoice) async -> CodingResult {
    isBusy = true
    defer { isBusy = false }
    let headerHex = String(format: "%03X", option.module.canHeader)
    let didHex = "22\(channelDIDHex(for: option.module.name))"
    do {
        _ = try await elm.sendUDS(header: headerHex, data: "1003")
        let readResp = try await elm.sendUDS(header: headerHex, data: didHex)
        guard !readResp.isError else {
            throw UDSError.readFailed("Lecture préalable refusée sur \(option.module.name)")
        }
        let writeResp = try await elm.sendUDS(header: headerHex, data: "2E\(didHex)\(choice.rawValueHex)")
        if writeResp.isError {
            throw UDSError.writeFailed("Écriture du choix '\(choice.label)' refusée par \(option.module.name)")
        }
        _ = try await elm.sendUDS(header: headerHex, data: "1001")
        let res = CodingResult(optionName: option.name, success: true, message: "✅ \(choice.label) appliqué sur \(option.module.name)")
        lastResult = res
        return res
    } catch {
        let res = CodingResult(optionName: option.name, success: false, message: error.localizedDescription)
        lastResult = res
        return res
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