import SwiftUI

struct CarIdentifyView: View {
    @EnvironmentObject var uds: UDSManager

    @Binding var vinInfo: VINInfo?
    @Binding var selectedCar: CarModel?
    var onConfirmed: () -> Void

    @State private var isReadingVIN = false
    @State private var vinError: String? = nil
    @State private var showManualPicker = false
    @State private var needsRadioChoice = false
    @State private var manualVIN = ""
    @State private var showVINInput = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {

                // Icône
                Image(systemName: "car.badge.questionmark")
                    .font(.system(size: 56))
                    .foregroundStyle(.blue)
                    .padding(.top, 24)

                Text("Identification du véhicule")
                    .font(.title2.bold())

                Text("L'application lit automatiquement ton VIN pour identifier ta voiture et afficher uniquement les options compatibles.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                // Bouton lecture VIN auto
                Button(action: readVINFromCar) {
                    HStack {
                        if isReadingVIN {
                            ProgressView()
                                .scaleEffect(0.8)
                                .tint(.white)
                        } else {
                            Image(systemName: "qrcode.viewfinder")
                        }
                        Text(isReadingVIN ? "Lecture en cours..." : "Lire le VIN depuis la voiture")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.blue, in: RoundedRectangle(cornerRadius: 14))
                    .foregroundStyle(.white)
                    .font(.headline)
                }
                .disabled(isReadingVIN)
                .padding(.horizontal)

                // Ou saisir manuellement
                Button("Saisir le VIN manuellement") {
                    showVINInput = true
                }
                .font(.subheadline)
                .foregroundStyle(.blue)

                // Ou choisir le modèle directement
                Button("Choisir mon modèle directement") {
                    showManualPicker = true
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)

                // Erreur
                if let error = vinError {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                    .padding()
                    .background(.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                    .padding(.horizontal)
                }

                // Résultat VIN
                if let vin = vinInfo {
                    VINResultCard(vin: vin, selectedCar: $selectedCar, onRadioNeeded: {
                        needsRadioChoice = true
                    })
                    .padding(.horizontal)
                }

                // Bouton continuer
                if let car = selectedCar {
                    VStack(spacing: 8) {
                        Text("Voiture sélectionnée : \(car.displayName)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Button(action: onConfirmed) {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                Text("Accéder aux options de codage")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(.green, in: RoundedRectangle(cornerRadius: 14))
                            .foregroundStyle(.white)
                            .font(.headline)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 32)
                }
            }
        }
        // Saisie VIN manuelle
        .sheet(isPresented: $showVINInput) {
            VINInputSheet(manualVIN: $manualVIN, onConfirm: { vin in
                processVIN(vin)
                showVINInput = false
            })
        }
        // Sélection modèle manuelle
        .sheet(isPresented: $showManualPicker) {
            CarPickerSheet(selected: $selectedCar)
        }
        // Choix radio (si nécessaire)
        .sheet(isPresented: $needsRadioChoice) {
            RadioPickerSheet(carModel: vinInfo?.model ?? .unknown, selected: $selectedCar)
        }
    }

    func readVINFromCar() {
        isReadingVIN = true
        vinError = nil

        Task {
            do {
                let info = try await uds.readVIN()
                await MainActor.run {
                    vinInfo = info
                    isReadingVIN = false
                    if !info.needsRadioSelection {
                        selectedCar = info.model
                    }
                    // Si la radio peut varier (T-Roc), on demande à l'utilisateur
                    if info.needsRadioSelection {
                        needsRadioChoice = true
                    }
                }
            } catch {
                await MainActor.run {
                    isReadingVIN = false
                    vinError = "Impossible de lire le VIN : \(error.localizedDescription)\nTu peux saisir ton VIN ou choisir ton modèle manuellement."
                }
            }
        }
    }

    func processVIN(_ vin: String) {
        let info = VINDecoder.describe(vin)
        vinInfo = info
        if !info.needsRadioSelection {
            selectedCar = info.model
        } else {
            needsRadioChoice = true
        }
    }
}

// MARK: - Carte résultat VIN
struct VINResultCard: View {
    let vin: VINInfo
    @Binding var selectedCar: CarModel?
    var onRadioNeeded: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("VIN détecté", systemImage: "checkmark.seal.fill")
                .font(.caption.bold())
                .foregroundStyle(.green)

            HStack {
                Text("VIN :")
                    .foregroundStyle(.secondary)
                Text(vin.vin)
                    .font(.system(.body, design: .monospaced))
            }

            HStack {
                Text("Marque :")
                    .foregroundStyle(.secondary)
                Text(vin.manufacturer)
            }

            HStack {
                Text("Année :")
                    .foregroundStyle(.secondary)
                Text(vin.displayYear)
            }

            HStack {
                Text("Modèle :")
                    .foregroundStyle(.secondary)
                Text(vin.model == .unknown ? "Non reconnu" : vin.model.displayName)
                    .foregroundStyle(vin.model == .unknown ? .orange : .primary)
            }

            if vin.needsRadioSelection {
                Button(action: onRadioNeeded) {
                    Label("Choisir ma radio / infotainment", systemImage: "radio")
                        .font(.subheadline)
                }
                .buttonStyle(.borderedProminent)
                .tint(.blue)
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - Feuille saisie VIN
struct VINInputSheet: View {
    @Binding var manualVIN: String
    var onConfirm: (String) -> Void
    @Environment(\.dismiss) var dismiss

    var isValidVIN: Bool { manualVIN.count == 17 }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Text("Ton VIN se trouve sur la plaque dans le pare-brise côté conducteur, sur la carte grise, ou dans le menu Infotainment > Info véhicule.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                TextField("VIN (17 caractères)", text: $manualVIN)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .font(.system(.body, design: .monospaced))
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
                    .padding(.horizontal)

                if !manualVIN.isEmpty && !isValidVIN {
                    Text("Le VIN doit faire exactement 17 caractères (\(manualVIN.count)/17)")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }

                Button("Confirmer") {
                    onConfirm(manualVIN.uppercased())
                }
                .buttonStyle(.borderedProminent)
                .disabled(!isValidVIN)

                Spacer()
            }
            .padding(.top)
            .navigationTitle("Saisir le VIN")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Annuler") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Sélection manuelle du modèle
struct CarPickerSheet: View {
    @Binding var selected: CarModel?
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            List(CarModel.allCases) { model in
                Button(action: {
                    selected = model
                    dismiss()
                }) {
                    HStack {
                        Text(model.displayName)
                        Spacer()
                        if selected == model {
                            Image(systemName: "checkmark")
                                .foregroundStyle(.blue)
                        }
                    }
                }
                .foregroundStyle(.primary)
            }
            .navigationTitle("Choisir mon modèle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Annuler") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Choix de la radio
struct RadioPickerSheet: View {
    let carModel: CarModel
    @Binding var selected: CarModel?
    @Environment(\.dismiss) var dismiss

    // Options radio disponibles selon la génération
    var radioOptions: [(CarModel, String)] {
        switch carModel.generation {
        case .tRocGen1:
            return [
                (.tRoc2019_MIB2, "Discovery Media (MIB2 standard)\nPas de navigation intégrée, pas de CarPlay sans fil"),
                (.tRoc2019_DiscoverPro, "Discover Pro (MIB2 High)\nNavigation intégrée, CarPlay sans fil possible"),
            ]
        case .tRocGen2:
            return [
                (.tRoc2022_MIB3, "Infotainment 3 (MIB3 standard)\nCarPlay sans fil, Android Auto sans fil"),
                (.tRoc2022_MIB3Plus, "Discover Pro (MIB3+)\nMIB3 avec navigation haute résolution"),
            ]
        default:
            return []
        }
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                Text("Le type de radio détermine quelles options sont disponibles. Regarde le nom affiché sur ton écran central au démarrage.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding()

                List(radioOptions, id: \.0) { (model, desc) in
                    Button(action: {
                        selected = model
                        dismiss()
                    }) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(model.radioSystem.rawValue)
                                .font(.body.weight(.medium))
                            Text(desc)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                    .foregroundStyle(.primary)
                }
            }
            .navigationTitle("Choisir ma radio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Annuler") { dismiss() }
                }
            }
        }
    }
}
