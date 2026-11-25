import Foundation

// MARK: - Option de codage
struct CodingOption: Identifiable {
    let id: String
    let name: String
    let description: String
    let category: OptionCategory
    let module: VAGModule
    let encoding: CodingEncoding
    let compatibleWith: [CarModel]
    var requiresRadio: [RadioSystem]? = nil
    var sfSymbol: String = "gearshape.fill"  // Icône SF Symbols
    var isRisky: Bool = false
    var choices: [CodingChoice]? = nil
    var choices: [CodingChoice]? = nil
    var warning: String? = nil
}

// MARK: - Catégories
enum OptionCategory: String, CaseIterable, Identifiable {
    var id: String { rawValue }
    case lighting   = "Éclairage"
    case comfort    = "Confort"
    case doors      = "Portes & Accès"
    case audio      = "Audio & Infotainment"
    case navigation = "Navigation"
    case safety     = "Sécurité"
    case display    = "Tableau de bord"
    case engine     = "Moteur"
    case assistance = "Assistances"
    case mirrors    = "Rétroviseurs"
    case windows    = "Vitres & Toit"
    case climate    = "Climatisation"
    case retrofit   = "Retrofit"

    var icon: String {
        switch self {
        case .lighting:   return "lightbulb.fill"
        case .comfort:    return "sofa.fill"
        case .doors:      return "door.left.hand.closed"
        case .audio:      return "music.note"
        case .navigation: return "map.fill"
        case .safety:     return "shield.fill"
        case .display:    return "gauge.with.needle"
        case .engine:     return "engine.combustion.fill"
        case .assistance: return "car.side.and.exclamationmark"
        case .mirrors:    return "mirror.side.left"
        case .windows:    return "car.top.radiowaves.rear"
        case .climate:    return "snowflake"
        case .retrofit:   return "wrench.and.screwdriver.fill"
        }
    }

    var color: String {
        switch self {
        case .lighting:   return "yellow"
        case .comfort:    return "blue"
        case .doors:      return "brown"
        case .audio:      return "purple"
        case .navigation: return "teal"
        case .safety:     return "red"
        case .display:    return "green"
        case .engine:     return "orange"
        case .assistance: return "cyan"
        case .mirrors:    return "indigo"
        case .windows:    return "mint"
        case .climate:    return "blue"
        case .retrofit:   return "gray"
        }
    }
}

// MARK: - Modules VAG
struct VAGModule {
    let address: String
    let name: String
    let canHeader: UInt32

    static let engine       = VAGModule(address: "01", name: "Moteur", canHeader: 0x7E0)
    static let abs          = VAGModule(address: "03", name: "Freins ABS", canHeader: 0x713)
    static let comfort      = VAGModule(address: "09", name: "Confort Central", canHeader: 0x714)
    static let instruments  = VAGModule(address: "17", name: "Tableau de bord", canHeader: 0x720)
    static let gateway      = VAGModule(address: "19", name: "Passerelle CAN", canHeader: 0x740)
    static let transmission = VAGModule(address: "02", name: "Boîte DSG", canHeader: 0x7E1)
    static let infotainment = VAGModule(address: "5F", name: "Infotainment MIB", canHeader: 0x77D)
    static let doorDriver   = VAGModule(address: "42", name: "Porte Conducteur", canHeader: 0x742)
    static let doorPassenger = VAGModule(address: "52", name: "Porte Passager", canHeader: 0x752)
    static let steering     = VAGModule(address: "44", name: "Direction Assistée", canHeader: 0x744)
    static let frontAssist  = VAGModule(address: "A5", name: "Front Assist", canHeader: 0x7A5)
    static let sound        = VAGModule(address: "A9", name: "Soundaktor", canHeader: 0x7A9)
    static let clima        = VAGModule(address: "08", name: "Climatisation", canHeader: 0x708)
    static let awd          = VAGModule(address: "22", name: "4Motion Haldex", canHeader: 0x722)
}

// MARK: - Encodage
struct CodingChoice: Identifiable, Equatable {
let id: String
let label: String
let rawValueHex: String
let stringValue: String
}
struct CodingChoice: Identifiable, Equatable {
let id: String
let label: String
let rawValueHex: String
let stringValue: String
}
enum CodingEncoding {
    case longCoding(byte: Int, bit: Int, value: Int)
    case adaptation(channel: String, value: String)
    case adaptationInt(channel: String, value: Int)
    case shortCoding(value: Int)
    case rawUDS(data: [UInt8])
    case choices([CodingChoice])
    case choices([CodingChoice])
}

// MARK: - Catalogue complet
struct VAGCodingCatalog {

    // MARK: - OPTIONS T-ROC (A1) — 09 Central Electrics
    static let tRocComfortOptions: [CodingOption] = [

        // === ÉCLAIRAGE ===
        CodingOption(
            id: "troc_coming_home",
            name: "Coming Home",
            description: "Les phares s'allument automatiquement quand tu déverrouilles la voiture pour éclairer ton chemin.",
            category: .lighting,
            module: .comfort,
            encoding: .adaptation(channel: "Abbiegelicht_vorn_Einstellung", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "house.fill"
        ),

        CodingOption(
            id: "troc_leaving_home",
            name: "Leaving Home",
            description: "Les phares s'allument quand tu déverrouilles depuis l'extérieur pour éclairer ton départ.",
            category: .lighting,
            module: .comfort,
            encoding: .adaptation(channel: "Leaving_home", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "figure.walk"
        ),

        CodingOption(
            id: "troc_coming_home_door",
            name: "Coming Home à l'ouverture de porte",
            description: "Les phares restent allumés quand tu ouvres la porte conducteur la nuit.",
            category: .lighting,
            module: .comfort,
            encoding: .adaptation(channel: "Coming_home_Tueroeffnung", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "door.left.hand.open"
        ),

        CodingOption(
            id: "troc_drl_always",
            name: "Feux de jour (DRL) toujours actifs",
            description: "Les feux diurnes s'allument dès le démarrage, sans attendre le mode automatique.",
            category: .lighting,
            module: .comfort,
            encoding: .adaptation(channel: "Tagfahrlicht_Betriebsart", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "sun.max.fill"
        ),

        CodingOption(
            id: "troc_drl_auto_only",
            name: "DRL uniquement en mode AUTO",
            description: "Les feux diurnes ne s'activent que lorsque la molette de phares est en position AUTO.",
            category: .lighting,
            module: .comfort,
            encoding: .adaptation(channel: "Tagfahrlicht_nur_bei_AUTO", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "a.circle.fill"
        ),

        CodingOption(
            id: "troc_rear_lights_drl",
            name: "Feux arrière avec les DRL",
            description: "Les feux de position arrière s'allument en même temps que les DRL à l'avant.",
            category: .lighting,
            module: .comfort,
            encoding: .adaptation(channel: "Tagfahrlicht_mit_Schlusslicht", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "chevron.backward.2"
        ),

        CodingOption(
            id: "troc_drl_dim_signal",
            name: "DRL atténués pendant le clignotant",
            description: "Le feu diurne côté tournant s'éteint (ou s'atténue) quand le clignotant clignote.",
            category: .lighting,
            module: .comfort,
            encoding: .adaptation(channel: "Tagfahrlicht_Abdunkelung_Blinker", value: "not active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "arrow.turn.up.right"
        ),

        CodingOption(
            id: "troc_corner_lights",
            name: "Phares de virage (Corner Lights)",
            description: "Les feux antibrouillard s'allument du côté où tu tournes pour éclairer les angles.",
            category: .lighting,
            module: .comfort,
            encoding: .adaptation(channel: "Abbiegelicht_vorn_Einstellung", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "arrow.left.and.right.circle.fill"
        ),

        CodingOption(
            id: "troc_fog_corner_door",
            name: "Feu antibrouillard côté porte ouverte",
            description: "Le feu antibrouillard s'allume du côté de la porte ouverte comme éclairage de sécurité.",
            category: .lighting,
            module: .comfort,
            encoding: .adaptation(channel: "Abbiegelicht_Tueroeffnung", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "door.left.hand.open"
        ),

        CodingOption(
            id: "troc_highbeam_fog_on",
            name: "Antibrouillard actif avec les pleins phares",
            description: "Les feux antibrouillard restent allumés même quand tu actives les pleins phares.",
            category: .lighting,
            module: .comfort,
            encoding: .longCoding(byte: 6, bit: 5, value: 1),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "headlight.high.beam.fill"
        ),

        CodingOption(
            id: "troc_emergency_braking_lights",
            name: "Feux de détresse freinage d'urgence",
            description: "Les feux de détresse clignotent automatiquement lors d'un freinage brusque.",
            category: .lighting,
            module: .comfort,
            encoding: .longCoding(byte: 22, bit: 5, value: 1),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "exclamationmark.triangle.fill"
        ),

        CodingOption(
            id: "troc_footwell_lights_driving",
            name: "Éclairage des pieds en roulant",
            description: "Les lumières de plancher restent allumées même en conduisant (pas seulement à l'arrêt).",
            category: .lighting,
            module: .comfort,
            encoding: .adaptation(channel: "Suchbeleuchtung_Fahren", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "figure.seated.seatbelt"
        ),

        CodingOption(
            id: "troc_headlamp_washers",
            name: "Lave-phares automatiques",
            description: "Les lave-phares se déclenchent automatiquement avec le lave-glace si les phares sont allumés.",
            category: .lighting,
            module: .comfort,
            encoding: .adaptation(channel: "Scheinwerferreinigungsanlage_Betriebsart", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "drop.fill"
        ),

        // === PORTES & ACCÈS ===
        CodingOption(
            id: "troc_acoustic_lock",
            name: "Klaxon confirmation fermeture",
            description: "Un bip de klaxon confirme que la voiture est bien verrouillée.",
            category: .doors,
            module: .comfort,
            encoding: .adaptation(channel: "Rueckmeldung_Schliessen_Signalhorn", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "lock.fill"
        ),

        CodingOption(
            id: "troc_acoustic_unlock",
            name: "Klaxon confirmation ouverture",
            description: "Un bip de klaxon confirme que la voiture est bien déverrouillée.",
            category: .doors,
            module: .comfort,
            encoding: .adaptation(channel: "Rueckmeldung_Oeffnen_Signalhorn", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "lock.open.fill"
        ),

        CodingOption(
            id: "troc_acoustic_global",
            name: "Confirmation acoustique globale",
            description: "Active ou désactive toutes les confirmations sonores (fermeture, ouverture, alarme).",
            category: .doors,
            module: .comfort,
            encoding: .adaptation(channel: "Rueckmeldung_global", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "speaker.wave.2.fill"
        ),

        CodingOption(
            id: "troc_auto_lock_speed",
            name: "Verrouillage automatique à vitesse",
            description: "Les portes se verrouillent automatiquement quand tu dépasses ~15 km/h.",
            category: .doors,
            module: .comfort,
            encoding: .longCoding(byte: 7, bit: 3, value: 1),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "speedometer"
        ),

        CodingOption(
            id: "troc_auto_unlock_park",
            name: "Déverrouillage automatique en P (DSG)",
            description: "Les portes se déverrouillent automatiquement quand tu mets le DSG en position P.",
            category: .doors,
            module: .comfort,
            encoding: .adaptation(channel: "Entriegelung_bei_P_Stellung", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "p.circle.fill"
        ),

        CodingOption(
            id: "troc_comfort_open_remote",
            name: "Ouverture confort par télécommande",
            description: "Maintenir le bouton d'ouverture ouvre toutes les vitres et le toit panoramique.",
            category: .doors,
            module: .comfort,
            encoding: .adaptation(channel: "Komfortbetaetigung_Oeffnen", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "key.fill"
        ),

        CodingOption(
            id: "troc_comfort_close_remote",
            name: "Fermeture confort par télécommande",
            description: "Maintenir le bouton de fermeture ferme toutes les vitres et le toit panoramique.",
            category: .doors,
            module: .comfort,
            encoding: .adaptation(channel: "Komfortbetaetigung_Schliessen", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "key.slash"
        ),

        // === RÉTROVISEURS ===
        CodingOption(
            id: "troc_mirror_fold_lock",
            name: "Repli rétroviseurs au verrouillage",
            description: "Les rétroviseurs se replient automatiquement quand tu fermes la voiture.",
            category: .mirrors,
            module: .doorDriver,
            encoding: .adaptation(channel: "Aussenspiegel_Klappfunktion", value: "Schliessen"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "mirror.side.left"
        ),

        CodingOption(
            id: "troc_mirror_fold_remote",
            name: "Repli rétroviseurs par télécommande",
            description: "Les rétroviseurs se replient et se déplient avec les boutons de la télécommande.",
            category: .mirrors,
            module: .doorDriver,
            encoding: .adaptation(channel: "Aussenspiegel_Fernbedienung", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "antenna.radiowaves.left.and.right"
        ),

        CodingOption(
            id: "troc_mirror_dip_reverse",
            name: "Rétroviseur passager incliné en marche arrière",
            description: "Le rétroviseur côté passager s'incline vers le bas pour voir le trottoir en manœuvre.",
            category: .mirrors,
            module: .doorPassenger,
            encoding: .longCoding(byte: 4, bit: 2, value: 1),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "arrow.down.to.line.compact"
        ),

        CodingOption(
            id: "troc_mirror_menu",
            name: "Menu repli rétroviseurs dans l'infotainment",
            description: "Affiche les options de repli des rétroviseurs dans le menu du système d'info.",
            category: .mirrors,
            module: .comfort,
            encoding: .adaptation(channel: "Aussenspiegel_Menusteuerung", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "slider.horizontal.3"
        ),

        // === VITRES & TOIT ===
        CodingOption(
            id: "troc_windows_terminal15",
            name: "Vitres avec contact allumage coupé",
            description: "Les vitres restent utilisables quelques secondes après avoir coupé le contact.",
            category: .windows,
            module: .comfort,
            encoding: .adaptation(channel: "Fensterheber_Nachlauf", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "car.window.left.badge.exclamationmark"
        ),

        CodingOption(
            id: "troc_rain_closing",
            name: "Fermeture automatique pluie",
            description: "Le toit et les vitres se ferment automatiquement quand le capteur de pluie détecte la pluie.",
            category: .windows,
            module: .comfort,
            encoding: .adaptation(channel: "Regenschliessen", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "cloud.rain.fill"
        ),

        CodingOption(
            id: "troc_sunroof_full",
            name: "Toit panoramique ouverture complète",
            description: "Permet l'ouverture complète du toit panoramique en un seul appui prolongé.",
            category: .windows,
            module: .comfort,
            encoding: .adaptation(channel: "Schiebedach_Vollöffnung", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "sun.max.fill"
        ),

        // === ESSUIE-GLACES ===
        CodingOption(
            id: "troc_rear_wiper_reverse",
            name: "Essuie-glace arrière en marche arrière",
            description: "L'essuie-glace arrière s'active automatiquement quand tu passes en marche arrière sous la pluie.",
            category: .comfort,
            module: .comfort,
            encoding: .adaptation(channel: "Heckwischer_bei_Rueckwaerts", value: "not active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "arrow.uturn.left.circle.fill"
        ),

        CodingOption(
            id: "troc_comfort_wiper",
            name: "Pré-essuyage confort",
            description: "Un essuyage est effectué avant de démarrer l'essuyage continu pour éviter de gratter à sec.",
            category: .comfort,
            module: .comfort,
            encoding: .adaptation(channel: "Komfortwischen", value: "not active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "wiper.and.drop.below.wiper"
        ),

        CodingOption(
            id: "troc_comfort_blinker",
            name: "Clignotant confort (nombre de flashs)",
            description: "Régle le nombre de clignotements lors d'un appui léger sur le levier (1 à 5 flashs).",
            category: .comfort,
            module: .comfort,
            encoding: .adaptationInt(channel: "Komfortblinken_Anzahl", value: 3),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "arrow.right"
        ),

        // === CONFORT & PROFILS ===
        CodingOption(
            id: "troc_driver_profile",
            name: "Personnalisation du profil conducteur (Charisma)",
            description: "Active le menu de personnalisation complète du profil de conduite dans l'infotainment.",
            category: .comfort,
            module: .comfort,
            encoding: .adaptation(channel: "Fahrprofilauswahl_Charisma", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "person.crop.circle.badge.checkmark"
        ),

        CodingOption(
            id: "troc_seat_heater_memory",
            name: "Mémoire chauffage siège",
            description: "Le niveau de chauffage du siège est mémorisé et restauré au prochain démarrage.",
            category: .comfort,
            module: .clima,
            encoding: .adaptation(channel: "Sitzheizung_Speicher", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "carseat.left.massage.and.heat.1"
        ),

        CodingOption(
            id: "troc_ambient_menu",
            name: "Menu éclairage ambiant étendu",
            description: "Affiche toutes les couleurs et zones d'éclairage ambiant dans le menu de personnalisation.",
            category: .comfort,
            module: .comfort,
            encoding: .adaptation(channel: "Ambientebeleuchtung_Menusteuerung", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "paintpalette.fill"
        ),

        // === START/STOP ===
        CodingOption(
            id: "troc_startstop_voltage",
            name: "Start/Stop seuil tension batterie",
            description: "Ajuste le seuil de tension batterie en dessous duquel le Start/Stop ne se déclenche pas.",
            category: .engine,
            module: .gateway,
            encoding: .adaptation(channel: "Start_Stop_Spannungsgrenze", value: "12.1"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "battery.75"
        ),

        // === INFOTAINMENT MIB ===
        CodingOption(
            id: "troc_offroad_display",
            name: "Affichage Off-Road & Boussole",
            description: "Active l'écran de données off-road avec boussole, angle de lacet et déclivité.",
            category: .display,
            module: .infotainment,
            encoding: .adaptation(channel: "Offroad_Anzeige", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "mountain.2.fill"
        ),

        CodingOption(
            id: "troc_driving_school",
            name: "Mode Conduite Accompagnée",
            description: "Active le mode école de conduite qui limite la vitesse et désactive certaines fonctions.",
            category: .display,
            module: .infotainment,
            encoding: .adaptation(channel: "Driving_School_Mode", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "graduationcap.fill",
            isRisky: false
        ),

        CodingOption(
            id: "troc_tpms_menu",
            name: "Pression pneus dans le menu",
            description: "Affiche le menu de surveillance de pression des pneus directement dans l'infotainment.",
            category: .display,
            module: .infotainment,
            encoding: .adaptation(channel: "RDKS_Menusteuerung", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "gauge.low"
        ),

        CodingOption(
            id: "troc_wireless_carplay",
            name: "CarPlay Sans Fil (Wireless)",
            description: "Active Apple CarPlay en Wi-Fi sans avoir à brancher le câble USB.",
            category: .audio,
            module: .infotainment,
            encoding: .adaptation(channel: "Apple_DIO_Wireless", value: "active"),
            compatibleWith: [.tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            requiresRadio: [.mib3, .mib3Plus],
            sfSymbol: "applelogo"
        ),

        CodingOption(
            id: "troc_android_auto_wireless",
            name: "Android Auto Sans Fil (Wireless)",
            description: "Active Android Auto en Wi-Fi sans câble USB.",
            category: .audio,
            module: .infotainment,
            encoding: .adaptation(channel: "AA_Wireless", value: "active"),
            compatibleWith: [.tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            requiresRadio: [.mib3, .mib3Plus],
            sfSymbol: "antenna.radiowaves.left.and.right.circle.fill"
        ),

        CodingOption(
            id: "troc_second_bluetooth",
            name: "Second téléphone Bluetooth",
            description: "Permet de connecter deux téléphones Bluetooth simultanément.",
            category: .audio,
            module: .infotainment,
            encoding: .adaptation(channel: "Zweites_Telefon_BT", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "phone.badge.plus"
        ),

        CodingOption(
            id: "troc_voice_control",
            name: "Commande vocale",
            description: "Active ou réactive la commande vocale pour contrôler la navigation et la musique.",
            category: .audio,
            module: .infotainment,
            encoding: .adaptation(channel: "Sprachbedienung", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "mic.fill"
        ),

        CodingOption(
            id: "troc_nav_activation",
            name: "Activation Navigation GPS",
            description: "Active le module de navigation intégré s'il a été désactivé par le constructeur.",
            category: .navigation,
            module: .infotainment,
            encoding: .adaptation(channel: "Navigation_aktiv", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "location.fill"
        ),

        CodingOption(
            id: "troc_speed_limit_display",
            name: "Affichage limitation de vitesse",
            description: "Affiche les panneaux de limitation de vitesse reconnus par la caméra sur le tableau de bord.",
            category: .display,
            module: .frontAssist,
            encoding: .longCoding(byte: 16, bit: 4, value: 1),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "speedometer"
        ),

        CodingOption(
            id: "troc_highbeam_assist",
            name: "Aide à l'éclairage automatique (Light Assist)",
            description: "Les pleins phares s'activent et se désactivent automatiquement selon le trafic.",
            category: .lighting,
            module: .frontAssist,
            encoding: .longCoding(byte: 21, bit: 5, value: 1),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "headlight.high.beam"
        ),

        // === TABLEAU DE BORD ===
        CodingOption(
            id: "troc_oil_temperature",
            name: "Affichage température huile",
            description: "Affiche la température d'huile moteur dans les informations du tableau de bord.",
            category: .display,
            module: .instruments,
            encoding: .adaptation(channel: "Oeltemperaturanzeige", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "thermometer.medium"
        ),

        CodingOption(
            id: "troc_lap_timer",
            name: "Chronomètre / Lap Timer",
            description: "Active le chronomètre de tour dans les fonctions sportives du tableau de bord.",
            category: .display,
            module: .instruments,
            encoding: .adaptation(channel: "Lap_Timer", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "timer"
        ),

        CodingOption(
            id: "troc_refuel_quantity",
            name: "Quantité rechargée au dernier plein",
            description: "Affiche combien de litres ont été ajoutés lors du dernier remplissage.",
            category: .display,
            module: .instruments,
            encoding: .adaptation(channel: "Tankfuellmenge", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "fuelpump.fill"
        ),

        CodingOption(
            id: "troc_battery_display",
            name: "Affichage tension batterie",
            description: "Affiche la tension de la batterie 12V dans les informations du tableau de bord.",
            category: .display,
            module: .instruments,
            encoding: .longCoding(byte: 6, bit: 2, value: 1),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "battery.100.bolt"
        ),

        CodingOption(
            id: "troc_needle_sweep",
            name: "Animation aiguilles au démarrage",
            description: "Les aiguilles du tableau de bord font un balayage complet à chaque démarrage.",
            category: .display,
            module: .instruments,
            encoding: .adaptation(channel: "Zeigerstaging", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "gauge.with.needle.fill"
        ),

        CodingOption(
            id: "troc_seatbelt_disable",
            name: "Désactiver alarme ceinture",
            description: "Désactive le bip de rappel de ceinture. ⚠️ La ceinture reste obligatoire légalement.",
            category: .safety,
            module: .instruments,
            encoding: .adaptation(channel: "Gurtwarner", value: "not active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "seatbelt",
            isRisky: true,
            warning: "La ceinture de sécurité reste obligatoire. Cette option désactive uniquement l'alarme sonore."
        ),

        CodingOption(
            id: "troc_temperature_unit",
            name: "Unité température (°C / °F)",
            description: "Bascule l'affichage de la température extérieure entre Celsius et Fahrenheit.",
            category: .display,
            module: .instruments,
            encoding: .adaptation(channel: "Temperaturanzeige_Einheit", value: "Celsius"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "thermometer.and.liquid.waves"
        ),

        // === ASSISTANCE ===
        CodingOption(
            id: "troc_esp_sport",
            name: "Mode Sport ESP (désactivation complète)",
            description: "Permet de désactiver totalement l'ESP via le bouton dédié pour une conduite sportive.",
            category: .safety,
            module: .abs,
            encoding: .adaptation(channel: "ESC_Modus", value: "ESC Sport"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "exclamationmark.circle.fill",
            isRisky: true,
            warning: "⚠️ Désactiver l'ESP réduit la stabilité du véhicule. Réservé à un usage sur circuit."
        ),

        CodingOption(
            id: "troc_xds",
            name: "XDS – Blocage différentiel électronique",
            description: "Ajuste l'intensité du différentiel électronique actif pour améliorer la traction en virage.",
            category: .engine,
            module: .abs,
            encoding: .adaptation(channel: "XDS_Einstellung", value: "stark"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "circle.and.line.horizontal"
        ),

        CodingOption(
            id: "troc_hill_start",
            name: "Hill Start Assist – sensibilité",
            description: "Ajuste la réactivité de l'aide au démarrage en côte (tôt / normal / tard).",
            category: .assistance,
            module: .abs,
            encoding: .adaptation(channel: "Anfahrhilfe_Einstellung", value: "early"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "arrow.up.forward.circle.fill"
        ),

        CodingOption(
            id: "troc_brake_disc_dry",
            name: "Séchage des disques de frein",
            description: "Active le séchage automatique des disques par léger freinage lors de pluie.",
            category: .assistance,
            module: .abs,
            encoding: .adaptation(channel: "Bremsscheiben_Trocknung", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "humidity.fill"
        ),

        CodingOption(
            id: "troc_lane_assist_delay",
            name: "Lane Assist – délai d'avertissement",
            description: "Ajuste la sensibilité du Lane Assist (précoce / normal / tardif).",
            category: .assistance,
            module: .frontAssist,
            encoding: .adaptation(channel: "Spurassistent_Schwelle", value: "early"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "road.lanes"
        ),

        CodingOption(
            id: "troc_acc_1kmh",
            name: "ACC – Réglage par pas de 1 km/h",
            description: "L'ACC (régulateur adaptatif) se règle par pas de 1 km/h au lieu de 10 km/h.",
            category: .assistance,
            module: .frontAssist,
            encoding: .adaptation(channel: "ACC_Schrittweite", value: "1km/h"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "1.circle.fill"
        ),

        // === SOUNDAKTOR ===
        CodingOption(
            id: "troc_soundaktor",
            name: "Volume Soundaktor (son moteur artificiel)",
            description: "Ajuste le volume du son moteur artificiel diffusé dans l'habitacle.",
            category: .audio,
            module: .sound,
            encoding: .adaptation(channel: "Soundaktor_Lautstaerke", value: "0"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "speaker.slash.fill"
        ),

        // === DSG ===
        CodingOption(
            id: "troc_dsg_sailing",
            name: "DSG Sailing Mode (roue libre)",
            description: "Le DSG passe au point mort en roue libre quand tu lèves le pied pour économiser du carburant.",
            category: .engine,
            module: .transmission,
            encoding: .adaptation(channel: "Segeln_Funktion", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "sailboat.fill"
        ),

        CodingOption(
            id: "troc_dsg_gear_display",
            name: "Affichage rapport DSG (D/S + chiffre)",
            description: "Affiche le rapport engagé en plus du mode D ou S dans le tableau de bord.",
            category: .display,
            module: .transmission,
            encoding: .adaptation(channel: "Ganganzeige_DSG", value: "D on"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "shift.fill"
        ),

        // === HALDEX 4MOTION ===
        CodingOption(
            id: "troc_haldex_sport",
            name: "Haldex 4Motion – Mode Sport",
            description: "Ajuste la répartition de couple Haldex pour plus de traction vers les roues arrière.",
            category: .engine,
            module: .awd,
            encoding: .adaptation(channel: "Haldex_Programm", value: "Sport"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "4.circle.fill"
        ),

        // === CLIMATISATION ===
        CodingOption(
            id: "troc_aircare_memory",
            name: "Mémoire filtre à air AirCare",
            description: "Mémorise le réglage du filtre AirCare pour la qualité de l'air en cabine.",
            category: .climate,
            module: .clima,
            encoding: .adaptation(channel: "AirCare_Speicher", value: "active"),
            compatibleWith: [.tRoc2019_MIB2, .tRoc2019_DiscoverPro, .tRoc2022_MIB3, .tRoc2022_MIB3Plus],
            sfSymbol: "aqi.medium"
        ),

        // === MIB3+ EXCLUSIF ===
        CodingOption(
            id: "troc_mib3_discover_menu",
            name: "Menu Discovery Pro (Discover Media)",
            description: "Active les menus avancés Discovery Pro avec toutes les options constructeur débloquées.",
            category: .audio,
            module: .infotainment,
            encoding: .adaptation(channel: "Discover_Pro_Menu", value: "active"),
            compatibleWith: [.tRoc2022_MIB3Plus],
            requiresRadio: [.mib3Plus],
            sfSymbol: "star.fill"
        ),
    ]

    // MARK: - OPTIONS GOLF 6 (5K)
    static let golf6Options: [CodingOption] = [

        // === ÉCLAIRAGE ===
        CodingOption(
            id: "golf6_coming_home",
            name: "Coming Home",
            description: "Les phares s'allument quand tu déverrouilles la voiture pour éclairer ton chemin.",
            category: .lighting,
            module: .comfort,
            encoding: .longCoding(byte: 17, bit: 5, value: 1),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "house.fill"
        ),

        CodingOption(
            id: "golf6_leaving_home",
            name: "Leaving Home",
            description: "Les phares s'allument quand tu déverrouilles depuis l'extérieur.",
            category: .lighting,
            module: .comfort,
            encoding: .longCoding(byte: 17, bit: 6, value: 1),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "figure.walk"
        ),

        CodingOption(
            id: "golf6_corner_lights",
            name: "Phares de virage (Corner Lights)",
            description: "Le feu antibrouillard côté tournant s'allume en dessous de 50 km/h.",
            category: .lighting,
            module: .comfort,
            encoding: .longCoding(byte: 14, bit: 7, value: 1),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "arrow.left.and.right.circle.fill"
        ),

        CodingOption(
            id: "golf6_drl_fog",
            name: "Feux de jour via antibrouillard",
            description: "Utilise les feux antibrouillard comme feux de jour (DRL).",
            category: .lighting,
            module: .comfort,
            encoding: .longCoding(byte: 14, bit: 7, value: 1),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "sun.max.fill"
        ),

        CodingOption(
            id: "golf6_emergency_lights",
            name: "Feux de détresse freinage d'urgence",
            description: "Les feux de détresse clignotent lors d'un freinage brusque.",
            category: .lighting,
            module: .comfort,
            encoding: .longCoding(byte: 22, bit: 5, value: 1),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "exclamationmark.triangle.fill"
        ),

        // === CONFORT ===
        CodingOption(
            id: "golf6_needle_sweep",
            name: "Animation aiguilles au démarrage",
            description: "Les aiguilles font un balayage complet à chaque démarrage du moteur.",
            category: .display,
            module: .instruments,
            encoding: .adaptation(channel: "Zeigerstaging", value: "active"),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "gauge.with.needle.fill"
        ),

        CodingOption(
            id: "golf6_lap_timer",
            name: "Chronomètre / Lap Timer",
            description: "Active le chronomètre de tour dans le tableau de bord.",
            category: .display,
            module: .instruments,
            encoding: .longCoding(byte: 7, bit: 0, value: 1),
            compatibleWith: [.golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "timer"
        ),

        CodingOption(
            id: "golf6_oil_temp",
            name: "Affichage température huile",
            description: "Affiche la température d'huile moteur dans le MFA.",
            category: .display,
            module: .instruments,
            encoding: .longCoding(byte: 7, bit: 1, value: 1),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "thermometer.medium"
        ),

        CodingOption(
            id: "golf6_battery_display",
            name: "Tension batterie dans le MFA",
            description: "Affiche la tension de la batterie 12V dans le compteur kilométrique.",
            category: .display,
            module: .instruments,
            encoding: .longCoding(byte: 6, bit: 2, value: 1),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "battery.100.bolt"
        ),

        CodingOption(
            id: "golf6_seatbelt_off",
            name: "Désactiver alarme ceinture",
            description: "Désactive le bip de rappel de ceinture.",
            category: .safety,
            module: .instruments,
            encoding: .longCoding(byte: 0, bit: 4, value: 0),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "seatbelt",
            isRisky: true,
            warning: "La ceinture reste obligatoire légalement."
        ),

        // === PORTES ===
        CodingOption(
            id: "golf6_auto_lock",
            name: "Verrouillage automatique à vitesse",
            description: "Les portes se verrouillent automatiquement au-dessus de 15 km/h.",
            category: .doors,
            module: .comfort,
            encoding: .longCoding(byte: 7, bit: 3, value: 1),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "speedometer"
        ),

        CodingOption(
            id: "golf6_comfort_windows",
            name: "Vitres par télécommande",
            description: "Ouvre ou ferme les vitres en maintenant le bouton de la télécommande.",
            category: .windows,
            module: .comfort,
            encoding: .adaptationInt(channel: "Fensterheber_Fernbedienung", value: 1),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "key.fill"
        ),

        CodingOption(
            id: "golf6_rain_closing",
            name: "Fermeture automatique pluie",
            description: "Les vitres et toit se ferment automatiquement quand il pleut.",
            category: .windows,
            module: .comfort,
            encoding: .adaptation(channel: "Regenschliessen", value: "active"),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "cloud.rain.fill"
        ),

        CodingOption(
            id: "golf6_rear_wiper_reverse",
            name: "Essuie-glace arrière en marche arrière",
            description: "L'essuie-glace arrière s'active automatiquement en marche arrière sous la pluie.",
            category: .comfort,
            module: .comfort,
            encoding: .longCoding(byte: 19, bit: 4, value: 1),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "arrow.uturn.left.circle.fill"
        ),

        CodingOption(
            id: "golf6_comfort_blinker",
            name: "Clignotant confort",
            description: "Ajuste le nombre de clignotements lors d'un appui léger sur le levier.",
            category: .comfort,
            module: .comfort,
            encoding: .adaptation(channel: "Komfortblinken_Anzahl", value: "3"),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "arrow.right"
        ),

        CodingOption(
            id: "golf6_mirror_fold",
            name: "Repli rétroviseurs au verrouillage",
            description: "Les rétroviseurs se replient automatiquement quand tu fermes la voiture.",
            category: .mirrors,
            module: .doorDriver,
            encoding: .longCoding(byte: 4, bit: 4, value: 1),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "mirror.side.left"
        ),

        CodingOption(
            id: "golf6_mirror_dip",
            name: "Rétroviseur passager incliné en marche arrière",
            description: "Le rétroviseur côté passager s'incline en marche arrière pour voir le trottoir.",
            category: .mirrors,
            module: .doorPassenger,
            encoding: .longCoding(byte: 4, bit: 2, value: 1),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "arrow.down.to.line.compact"
        ),

        // === MOTEUR & TRANSMISSION ===
        CodingOption(
            id: "golf6_esp_off",
            name: "Désactivation ESP complète",
            description: "Permet de désactiver totalement l'ESP via un appui long sur le bouton.",
            category: .safety,
            module: .abs,
            encoding: .adaptation(channel: "ESC_Modus", value: "ESC OFF"),
            compatibleWith: [.golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "exclamationmark.circle.fill",
            isRisky: true,
            warning: "⚠️ Désactiver l'ESP réduit la stabilité. À utiliser uniquement sur circuit."
        ),

        CodingOption(
            id: "golf6_dsg_launch",
            name: "DSG Launch Control",
            description: "Active la fonction Launch Control pour des démarrages sportifs avec le DSG.",
            category: .engine,
            module: .transmission,
            encoding: .adaptation(channel: "Launch_Control", value: "active"),
            compatibleWith: [.golf6_GTI, .golf6_R],
            sfSymbol: "bolt.fill",
            isRisky: true,
            warning: "Le Launch Control sollicite fortement la boîte DSG. Usage circuit uniquement."
        ),

        CodingOption(
            id: "golf6_xds",
            name: "XDS – Différentiel électronique actif",
            description: "Active ou ajuste le XDS pour améliorer la traction en virage.",
            category: .engine,
            module: .abs,
            encoding: .adaptation(channel: "XDS_Einstellung", value: "stark"),
            compatibleWith: [.golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "circle.and.line.horizontal"
        ),

        CodingOption(
            id: "golf6_hill_hold",
            name: "Hill Hold Assist",
            description: "Aide au démarrage en côte – ajuste la sensibilité.",
            category: .assistance,
            module: .abs,
            encoding: .adaptation(channel: "Anfahrhilfe_Einstellung", value: "early"),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "arrow.up.forward.circle.fill"
        ),

        CodingOption(
            id: "golf6_seat_heater",
            name: "Mémoire chauffage siège",
            description: "Le niveau de chauffage du siège est mémorisé au redémarrage.",
            category: .comfort,
            module: .clima,
            encoding: .adaptation(channel: "Sitzheizung_Speicher", value: "active"),
            compatibleWith: [.golf6_Base, .golf6_GTI, .golf6_GTD, .golf6_R],
            sfSymbol: "carseat.left.massage.and.heat.1"
        ),
    ]

    // MARK: - Accès par modèle
    static func options(for model: CarModel) -> [CodingOption] {
        let allOptions = tRocComfortOptions + golf6Options
        return allOptions.filter { $0.compatibleWith.contains(model) }
    }

    static func demoOptions(for model: CarModel) -> [CodingOption] {
        return options(for: model)
    }
}
