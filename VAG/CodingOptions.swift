import Foundation

// MARK: - Option de codage
struct CodingOption: Identifiable {
    let id: String               // Identifiant unique
    let name: String             // Nom affiché à l'utilisateur
    let description: String      // Explication simple
    let category: OptionCategory // Catégorie (Confort, Audio, Éclairage...)
    let module: VAGModule        // Calculateur concerné
    let encoding: CodingEncoding // Comment appliquer le codage
    let compatibleWith: [CarModel] // Modèles compatibles
    var requiresRadio: [RadioSystem]? = nil // Si limité à certaines radios
    var isRisky: Bool = false    // Avertissement si risqué
    var warning: String? = nil   // Message d'avertissement
}

// MARK: - Catégories
enum OptionCategory: String, CaseIterable {
    case comfort    = "🛋 Confort"
    case lighting   = "💡 Éclairage"
    case audio      = "🎵 Audio & Infotainment"
    case navigation = "🗺 Navigation"
    case safety     = "🛡 Sécurité & Assistances"
    case display    = "📊 Tableau de bord"
    case doors      = "🚪 Portes & Accès"
    case engine     = "⚙️ Moteur & Transmission"
}

// MARK: - Modules VAG (calculateurs)
struct VAGModule {
    let address: String   // Adresse du calculateur (ex: "01" = moteur, "19" = gateway)
    let name: String      // Nom lisible
    let canHeader: String // Header CAN pour les requêtes UDS

    // Modules principaux VAG
    static let engine      = VAGModule(address: "01", name: "Moteur",           canHeader: "7E0")
    static let gearbox     = VAGModule(address: "02", name: "Boîte de vitesses", canHeader: "7E1")
    static let abs         = VAGModule(address: "03", name: "ABS / ESP",         canHeader: "713")
    static let comfort     = VAGModule(address: "09", name: "Électronique centrale (BCM)", canHeader: "714")
    static let gateway     = VAGModule(address: "19", name: "Passerelle (Gateway)",        canHeader: "740")
    static let infotainment = VAGModule(address: "5F", name: "Infotainment (Radio)",       canHeader: "77D")
    static let instruments = VAGModule(address: "17", name: "Tableau de bord",             canHeader: "714")
    static let doors       = VAGModule(address: "42", name: "Portes (Confort)",             canHeader: "7A5")
    static let steering    = VAGModule(address: "44", name: "Direction assistée",           canHeader: "712")
    static let park        = VAGModule(address: "76", name: "Aide au stationnement",        canHeader: "760")
    static let camera      = VAGModule(address: "6C", name: "Caméra de recul",              canHeader: "740")
}

// MARK: - Encodage d'une option
// Différents types de codage VAG
enum CodingEncoding {
    // Codage long (byte coding) : modifier un byte à une position précise
    case longCoding(byte: Int, bit: Int, value: Bool)

    // Adaptation : écrire une valeur dans un canal d'adaptation
    case adaptation(channel: Int, value: Int)

    // Codage court (valeur entière)
    case shortCoding(currentValue: Int, newValue: Int)

    // Séquence UDS brute (pour les cas complexes)
    case rawUDS(requests: [(header: String, data: String)])
}

// MARK: - Catalogue des options VAG
struct VAGCodingCatalog {

    /// Retourne toutes les options compatibles avec un modèle donné
    static func options(for model: CarModel) -> [CodingOption] {
        return allOptions.filter { option in
            option.compatibleWith.contains(model) || option.compatibleWith.contains(.unknown)
        }
    }

    /// Toutes les options du catalogue
    static let allOptions: [CodingOption] = tRocOptions + golf6Options + commonOptions

    // MARK: - Options T-Roc
    static let tRocOptions: [CodingOption] = [

        // --- CONFORT ---
        CodingOption(
            id: "troc_horn_lock",
            name: "Klaxon au verrouillage",
            description: "Le klaxon bipe une fois quand tu verrouilles la voiture.",
            category: .doors,
            module: .comfort,
            encoding: .adaptation(channel: 2, value: 3),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus]
        ),

        CodingOption(
            id: "troc_horn_unlock",
            name: "Klaxon au déverrouillage",
            description: "Le klaxon bipe deux fois quand tu déverrouilles la voiture.",
            category: .doors,
            module: .comfort,
            encoding: .adaptation(channel: 2, value: 2),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus]
        ),

        CodingOption(
            id: "troc_window_rain_close",
            name: "Fermeture vitres si pluie (capteur pluie)",
            description: "Les vitres se ferment automatiquement si le capteur de pluie détecte de l'eau.",
            category: .comfort,
            module: .comfort,
            encoding: .longCoding(byte: 2, bit: 2, value: true),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus]
        ),

        CodingOption(
            id: "troc_ambient_light",
            name: "Éclairage d'ambiance - couleur personnalisée",
            description: "Active plus de couleurs pour l'éclairage d'ambiance intérieur.",
            category: .lighting,
            module: .comfort,
            encoding: .adaptation(channel: 72, value: 1),
            compatibleWith: [.tRoc2022_MIB3, .tRoc2022_MIB3Plus]
        ),

        // --- AUDIO / INFOTAINMENT ---
        CodingOption(
            id: "troc_carplay_wireless",
            name: "CarPlay sans fil",
            description: "Active CarPlay sans avoir à brancher ton iPhone avec un câble.",
            category: .audio,
            module: .infotainment,
            encoding: .adaptation(channel: 15, value: 1),
            compatibleWith: [.tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            requiresRadio: [.mib3, .mib3Plus],
            warning: "Nécessite un iPhone compatible et iOS 14+. Fonctionne uniquement avec MIB3."
        ),

        CodingOption(
            id: "troc_carplay_wireless_mib2",
            name: "CarPlay sans fil (MIB2)",
            description: "Active CarPlay sans fil sur les radios MIB2 High (Discover Pro).",
            category: .audio,
            module: .infotainment,
            encoding: .adaptation(channel: 15, value: 1),
            compatibleWith: [.tRoc2019_DiscoverPro],
            requiresRadio: [.mib2High],
            warning: "MIB2 de base (Discovery Media) ne supporte pas CarPlay sans fil."
        ),

        CodingOption(
            id: "troc_android_auto_wireless",
            name: "Android Auto sans fil",
            description: "Active Android Auto sans fil.",
            category: .audio,
            module: .infotainment,
            encoding: .adaptation(channel: 16, value: 1),
            compatibleWith: [.tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            requiresRadio: [.mib3, .mib3Plus],
            warning: "Nécessite Android 11+ et un téléphone compatible Android Auto."
        ),

        CodingOption(
            id: "troc_voice_command",
            name: "Commande vocale (Voice Control)",
            description: "Active la commande vocale étendue pour contrôler la navigation, le téléphone et la musique.",
            category: .audio,
            module: .infotainment,
            encoding: .adaptation(channel: 25, value: 1),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus]
        ),

        // --- NAVIGATION ---
        CodingOption(
            id: "troc_nav_activation",
            name: "Activer la navigation (sans module d'origine)",
            description: "Active les fonctions de navigation sur les radios qui n'ont pas la navigation d'usine.",
            category: .navigation,
            module: .infotainment,
            encoding: .adaptation(channel: 5, value: 1),
            compatibleWith: [.tRoc2019_MIB2],
            requiresRadio: [.mib2],
            isRisky: true,
            warning: "⚠️ Nécessite une carte SD avec les cartes. Sans carte SD valide, la navigation peut planter."
        ),

        CodingOption(
            id: "troc_speed_limit_display",
            name: "Affichage limitation de vitesse (panneau dans tableau de bord)",
            description: "Affiche la limitation de vitesse détectée par la caméra dans le tableau de bord.",
            category: .display,
            module: .instruments,
            encoding: .adaptation(channel: 60, value: 1),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus]
        ),

        CodingOption(
            id: "troc_traffic_sign",
            name: "Reconnaissance des panneaux de signalisation",
            description: "Affiche les panneaux de route détectés dans le tableau de bord.",
            category: .safety,
            module: .camera,
            encoding: .adaptation(channel: 1, value: 1),
            compatibleWith: [.tRoc2022_MIB3, .tRoc2022_MIB3Plus]
        ),

        // --- ÉCLAIRAGE ---
        CodingOption(
            id: "troc_daytime_dip",
            name: "Feux de jour avec phares allumés (DRL + phares simultanés)",
            description: "Les feux de jour restent allumés même quand les phares sont activés.",
            category: .lighting,
            module: .comfort,
            encoding: .longCoding(byte: 4, bit: 3, value: true),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus]
        ),

        CodingOption(
            id: "troc_coming_home",
            name: "Coming Home / Leaving Home (phares automatiques)",
            description: "Les phares restent allumés quelques secondes après avoir verrouillé ou déverrouillé la voiture.",
            category: .lighting,
            module: .comfort,
            encoding: .adaptation(channel: 31, value: 30),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus]
        ),

        CodingOption(
            id: "troc_rear_wiper_reverse",
            name: "Essuie-glace arrière auto en marche arrière",
            description: "L'essuie-glace arrière s'active automatiquement quand tu passes en marche arrière (avec essuie-glace avant actif).",
            category: .comfort,
            module: .comfort,
            encoding: .adaptation(channel: 100, value: 1),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus]
        ),
    ]

    // MARK: - Options Golf 6
    static let golf6Options: [CodingOption] = [

        CodingOption(
            id: "golf6_horn_lock",
            name: "Klaxon au verrouillage",
            description: "Le klaxon bipe une fois quand tu verrouilles la voiture.",
            category: .doors,
            module: .comfort,
            encoding: .adaptation(channel: 2, value: 3),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R]
        ),

        CodingOption(
            id: "golf6_needles_sweep",
            name: "Animation aiguilles au démarrage",
            description: "Les aiguilles du tableau de bord font un tour complet au démarrage (effet sportif).",
            category: .display,
            module: .instruments,
            encoding: .adaptation(channel: 60, value: 1),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R]
        ),

        CodingOption(
            id: "golf6_lap_timer",
            name: "Chronomètre / Lap timer",
            description: "Active le chronomètre dans le menu du tableau de bord.",
            category: .display,
            module: .instruments,
            encoding: .adaptation(channel: 70, value: 1),
            compatibleWith: [.golf6_GTI, .golf6_GTD, .golf6_R]
        ),

        CodingOption(
            id: "golf6_dsg_launch",
            name: "Launch Control DSG",
            description: "Active le launch control pour les boîtes DSG.",
            category: .engine,
            module: .gearbox,
            encoding: .adaptation(channel: 5, value: 1),
            compatibleWith: [.golf6_GTI, .golf6_GTD, .golf6_R],
            isRisky: true,
            warning: "⚠️ Réservé aux boîtes DSG. Ne pas utiliser avec une boîte manuelle. Peut augmenter l'usure."
        ),

        CodingOption(
            id: "golf6_bat_display",
            name: "Affichage tension batterie",
            description: "Affiche la tension de la batterie dans le menu tableau de bord.",
            category: .display,
            module: .instruments,
            encoding: .adaptation(channel: 50, value: 1),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R]
        ),

        CodingOption(
            id: "golf6_oiltemp",
            name: "Affichage température huile",
            description: "Affiche la température d'huile dans le tableau de bord.",
            category: .display,
            module: .instruments,
            encoding: .adaptation(channel: 48, value: 1),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R]
        ),

        CodingOption(
            id: "golf6_coming_home",
            name: "Coming Home / Leaving Home",
            description: "Les phares restent allumés quelques secondes après verrouillage/déverrouillage.",
            category: .lighting,
            module: .comfort,
            encoding: .adaptation(channel: 31, value: 30),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R]
        ),

        CodingOption(
            id: "golf6_esp_off",
            name: "Désactivation ESP complète (Sport mode)",
            description: "Permet de désactiver totalement l'ESP via un appui long sur le bouton ESP.",
            category: .safety,
            module: .abs,
            encoding: .adaptation(channel: 10, value: 1),
            compatibleWith: [.golf6_GTI, .golf6_GTD, .golf6_R],
            isRisky: true,
            warning: "⚠️ Désactiver l'ESP réduit la stabilité. À utiliser uniquement sur circuit."
        ),
    ]

    // MARK: - Options communes (tous modèles)
    static let commonOptions: [CodingOption] = [
        CodingOption(
            id: "common_seatbelt_chime",
            name: "Désactiver alarme ceinture de sécurité",
            description: "Désactive le bip de rappel de ceinture. ⚠️ La ceinture reste obligatoire légalement.",
            category: .safety,
            module: .instruments,
            encoding: .adaptation(channel: 1, value: 0),
            compatibleWith: CarModel.allCases,
            isRisky: false,
            warning: "La ceinture de sécurité reste obligatoire. Cette option désactive uniquement le bip sonore."
        ),
    ]
}
