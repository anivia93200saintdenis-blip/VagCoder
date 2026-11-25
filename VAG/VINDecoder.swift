import Foundation

// MARK: - Modèles de voiture supportés
enum CarModel: String, CaseIterable, Identifiable {
    var id: String { rawValue }

    // T-Roc toutes générations
    case tRoc2019_MIB2       = "T-Roc 2019 (Discovery Media / MIB2)"
    case tRoc2019_DiscoverPro = "T-Roc 2019 (Discover Pro / MIB2 High)"
    case tRoc2022_MIB3       = "T-Roc 2022 (MIB3 / Infotainment 3)"
    case tRoc2022_MIB3Plus   = "T-Roc 2022 (MIB3+ / Discover Pro)"

    // Golf 6 toutes versions
    case golf6_Base          = "Golf 6 (2008-2012) - Diesel/Essence"
    case golf6_GTI           = "Golf 6 GTI"
    case golf6_GTD           = "Golf 6 GTD"
    case golf6_R             = "Golf 6 R"

    // Inconnu / Manuel
    case unknown             = "Modèle inconnu / Sélection manuelle"

    var displayName: String { rawValue }

    var generation: CarGeneration {
        switch self {
        case .tRoc2019_MIB2, .tRoc2019_DiscoverPro:
            return .tRocGen1
        case .tRoc2022_MIB3, .tRoc2022_MIB3Plus:
            return .tRocGen2
        case .golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R:
            return .golf6
        case .unknown:
            return .unknown
        }
    }

    var radioSystem: RadioSystem {
        switch self {
        case .tRoc2019_MIB2:
            return .mib2
        case .tRoc2019_DiscoverPro:
            return .mib2High
        case .tRoc2022_MIB3:
            return .mib3
        case .tRoc2022_MIB3Plus:
            return .mib3Plus
        case .golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R:
            return .rcd510
        case .unknown:
            return .unknown
        }
    }
}

enum CarGeneration {
    case tRocGen1   // 2017-2021
    case tRocGen2   // 2022+
    case golf6      // 2008-2012
    case unknown
}

enum RadioSystem: String {
    case rcd310     = "RCD 310"
    case rcd510     = "RCD 510"
    case mib1       = "MIB1 (Composition)"
    case mib2       = "MIB2 (Discovery Media)"
    case mib2High   = "MIB2 High (Discover Pro)"
    case mib3       = "MIB3 (Infotainment 3)"
    case mib3Plus   = "MIB3+ (Discover Pro)"
    case unknown    = "Inconnu"
}

// MARK: - VINDecoder
struct VINDecoder {

    /// Décode un VIN et retourne le modèle de voiture correspondant
    static func decode(_ vin: String) -> CarModel {
        guard vin.count == 17 else { return .unknown }

        let chars = Array(vin)

        // Positions VIN (0-indexé) :
        // 0-2  : WMI (World Manufacturer Identifier)
        // 3    : Division / Marque
        // 4    : Ligne de modèle
        // 5    : Série / Carrosserie
        // 6    : Moteur
        // 7    : Sécurité
        // 8    : Check digit
        // 9    : Année modèle
        // 10   : Usine
        // 11-16: Numéro de série

        let wmi = String(chars[0..<3])
        let modelLine = chars[4]
        let yearChar = chars[9]
        let modelYear = decodeYear(yearChar)

        print("[VIN] WMI: \(wmi) | Ligne: \(modelLine) | Année: \(modelYear)")

        // Volkswagen WMIs courants
        // WVG = VW Wolfsburg (SUV/crossover)
        // WVW = VW Wolfsburg (berline)
        // 1VW = VW USA

        guard wmi.hasPrefix("WV") || wmi.hasPrefix("1V") || wmi == "WVG" else {
            print("[VIN] ⚠️ WMI inconnu : \(wmi)")
            return .unknown
        }

        // T-Roc : code modèle A1
        // Golf 6 : code modèle 1K, 5K
        switch (wmi, String(modelLine), modelYear) {

        // --- T-Roc Gen 1 (2017-2021) ---
        case ("WVG", "A", 2019), ("WVG", "A", 2020), ("WVG", "A", 2021),
             ("WVG", "A", 2017), ("WVG", "A", 2018),\n             ("WVG", "Z", 2017), ("WVG", "Z", 2018), ("WVG", "Z", 2019), ("WVG", "Z", 2020), ("WVG", "Z", 2021):
            // On ne peut pas distinguer MIB2 de MIB2 High depuis le VIN seul
            // On proposera à l'utilisateur de choisir sa radio
            return .tRoc2019_MIB2

        // --- T-Roc Gen 2 (2022+) ---
        case ("WVG", "A", 2022), ("WVG", "A", 2023), ("WVG", "A", 2024), ("WVG", "A", 2025),\n             ("WVG", "Z", 2022), ("WVG", "Z", 2023), ("WVG", "Z", 2024), ("WVG", "Z", 2025):
            return .tRoc2022_MIB3

        // --- Golf 6 (2008-2012) ---
        case (_, "1", 2008), (_, "1", 2009), (_, "1", 2010), (_, "1", 2011), (_, "1", 2012):
            if wmi.hasPrefix("WV") {
                // GTI / GTD / R se distinguent par la position 6 (moteur)
                let engineCode = chars[5]
                switch engineCode {
                case "G": return .golf6_GTI
                case "H": return .golf6_GTD
                case "R": return .golf6_R
                default:  return .golf6_Base
                }
            }
            return .golf6_Base

        default:
            return .unknown
        }
    }

    /// Décode l'année modèle depuis le caractère VIN (position 9)
    static func decodeYear(_ char: Character) -> Int {
        // Table VIN année : A=1980, B=1981 ... Y=2000, 1=2001 ... 9=2009, A=2010 (cycle de 30)
        let yearMap: [Character: Int] = [
            "A": 2010, "B": 2011, "C": 2012, "D": 2013, "E": 2014,
            "F": 2015, "G": 2016, "H": 2017, "J": 2018, "K": 2019,
            "L": 2020, "M": 2021, "N": 2022, "P": 2023, "R": 2024,
            "S": 2025, "T": 2026
        ]
        return yearMap[char] ?? 0
    }

    /// Retourne les informations lisibles du VIN
    static func describe(_ vin: String) -> VINInfo {
        guard vin.count == 17 else {
            return VINInfo(vin: vin, manufacturer: "Inconnu", year: 0, model: .unknown, needsRadioSelection: false)
        }

        let chars = Array(vin)
        let model = decode(vin)
        let year = decodeYear(chars[9])

        // Pour le T-Roc on doit demander la radio à l'utilisateur car non lisible dans le VIN
        let needsRadioSelection = model.generation == .tRocGen1 || model.generation == .tRocGen2

        return VINInfo(
            vin: vin,
            manufacturer: "Volkswagen",
            year: year,
            model: model,
            needsRadioSelection: needsRadioSelection
        )
    }
}

// MARK: - VINInfo
struct VINInfo {
    let vin: String
    let manufacturer: String
    let year: Int
    let model: CarModel
    let needsRadioSelection: Bool  // Vrai si on doit demander à l'utilisateur sa radio

    var displayYear: String {
        year > 0 ? String(year) : "Année inconnue"
    }
}
