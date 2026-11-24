# VagCoder

Application iOS de diagnostic et codage VAG (Volkswagen), compatible iPhone 15 Pro Max et iPad Pro M4.

## Structure du projet

```
VagCoder/
├── App/
│   ├── VagCoderApp.swift       # Point d'entrée de l'app
│   └── Info.plist              # Permissions Bluetooth
├── BLE/
│   ├── BLEManager.swift        # Connexion Bluetooth Low Energy
│   └── ELMManager.swift        # Communication ELM327 (AT commands)
├── VAG/
│   ├── VINDecoder.swift        # Décodage VIN → identification voiture
│   ├── CodingOptions.swift     # Catalogue des options (T-Roc, Golf 6)
│   └── UDSManager.swift        # Protocole UDS → écriture dans les calculateurs
└── UI/
    ├── ContentView.swift        # Navigation principale
    ├── ConnectionView.swift     # Scan BLE + connexion adaptateur
    ├── CarIdentifyView.swift    # Lecture VIN + sélection modèle
    ├── ModuleListView.swift     # Liste des options par catégorie
    └── OptionToggleView.swift   # Toggle par option
```

## Compatibilité

- **iPhone** : iPhone 15 Pro Max (iOS 17+)
- **iPad** : iPad Pro M4 2024 (iPadOS 17+)
- **Adaptateur** : MacLean OBD Bluetooth Low Energy 2 (ELM327 BLE)
- **Voitures** :
  - VW T-Roc 2017-2024 (MIB2, MIB2 High, MIB3, MIB3+)
  - VW Golf 6 2008-2012 (Base, GTI, GTD, R)

## Installation (depuis Windows avec Sideloadly)

1. Ouvrir le projet dans VS Code (édition du code)
2. Compiler l'IPA via un service CI/CD (GitHub Actions ou Codemagic)
3. Ouvrir Sideloadly
4. Brancher iPhone/iPad en USB
5. Glisser l'IPA dans Sideloadly
6. Entrer son Apple ID
7. Cliquer Start

L'app expire après 7 jours avec un compte gratuit → re-signer avec Sideloadly.

## Ajouter des options

Pour ajouter une nouvelle option de codage, ouvrir `VAG/CodingOptions.swift`
et ajouter une entrée dans `allOptions`, `tRocOptions` ou `golf6Options` :

```swift
CodingOption(
    id: "mon_option_unique",
    name: "Nom affiché à l'utilisateur",
    description: "Explication simple de ce que ça fait.",
    category: .comfort,          // Catégorie (confort, éclairage, audio...)
    module: .comfort,            // Calculateur cible
    encoding: .adaptation(channel: 42, value: 1),  // Type de codage
    compatibleWith: [.tRoc2019_MIB2, .tRoc2022_MIB3]  // Modèles compatibles
)
```

## Notes techniques

- La couche BLE utilise CoreBluetooth (iOS natif)
- Les UUID BLE de l'ELM327 : Service `FFE0`, Caractéristique `FFE1`
- Si ton adaptateur utilise d'autres UUID, modifier `BLEManager.swift` lignes 25-26
- Les requêtes UDS utilisent les services 10 (session), 22 (lecture), 2E (écriture)
- Le protocole CAN VAG utilise des headers 11 bits (7xx)
