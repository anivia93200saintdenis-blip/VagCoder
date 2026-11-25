import SwiftUI

// MARK: - Vue détail / activation d'une option
struct OptionToggleView: View {
@EnvironmentObject var uds: UDSManager

let option: CodingOption
var isDemoMode: Bool = false

@State private var isEnabled = false
@State private var selectedChoiceIndex = 0
@State private var isLoading = false
@State private var isReadingState = false
@State private var readStatusText: String? = nil
@State private var showWarning = false
@State private var pendingEnable: Bool? = nil
@State private var pendingChoice: CodingChoice? = nil
@State private var showResult: CodingResult? = nil

private var accentColor: Color {
    chipColor(option.category.color)
}

var body: some View {
    List {
        Section("Option") {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(accentColor.opacity(0.12))
                        .frame(width: 44, height: 44)
                    Image(systemName: option.sfSymbol)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(accentColor)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(option.name)
                        .font(.headline)
                    Text(option.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)

            if isReadingState {
                HStack {
                    Text("Lecture calculateur en cours...")
                        .foregroundStyle(.secondary)
                    Spacer()
                    ProgressView()
                }
            } else if let status = readStatusText {
                Text(status)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            if isLoading {
                HStack {
                    Text("Traitement en cours...")
                        .foregroundStyle(.secondary)
                    Spacer()
                    ProgressView()
                }
            } else if let choices = option.choices, !choices.isEmpty {
                Picker("Choix", selection: Binding(
                    get: { selectedChoiceIndex },
                    set: { newIndex in
                        guard choices.indices.contains(newIndex) else { return }
                        let chosen = choices[newIndex]
                        if option.isRisky && newIndex > 0 {
                            pendingChoice = chosen
                            showWarning = true
                        } else {
                            selectedChoiceIndex = newIndex
                            applyChoice(chosen)
                        }
                    }
                )) {
                    ForEach(Array(choices.enumerated()), id: \.element.id) { idx, item in
                        Text(item.label).tag(idx)
                    }
                }
            } else {
                Toggle("Activer l'option", isOn: Binding(
                    get: { isEnabled },
                    set: { newValue in
                        if option.isRisky && newValue {
                            pendingEnable = newValue
                            showWarning = true
                        } else {
                            applyOption(enable: newValue)
                        }
                    }
                ))
                .tint(.blue)
            }
        }

        Section("Calculateur") {
            LabeledContent("Module", value: "\(option.module.address) — \(option.module.name)")
            LabeledContent("Catégorie", value: option.category.rawValue)
            LabeledContent("Mode", value: isDemoMode ? "Démo (simulation)" : "Véhicule")
        }

        if let warning = option.warning {
            Section("Avertissement") {
                Text(warning)
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }

        if let result = showResult {
            Section("Résultat") {
                HStack(spacing: 8) {
                    Image(systemName: result.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(result.success ? .green : .red)
                    Text(result.message)
                        .font(.caption)
                        .foregroundStyle(result.success ? .green : .red)
                }
            }
        }
    }
    .navigationTitle(option.name)
    .navigationBarTitleDisplayMode(.inline)
    .task {
        await refreshStateFromECU()
    }
    .alert("Attention", isPresented: $showWarning) {
        Button("Annuler", role: .cancel) {
            pendingEnable = nil
            pendingChoice = nil
        }
        Button("Activer quand même", role: .destructive) {
            if let choice = pendingChoice, let choices = option.choices, let idx = choices.firstIndex(of: choice) {
                selectedChoiceIndex = idx
                applyChoice(choice)
            } else if let en = pendingEnable {
                applyOption(enable: en)
            }
            pendingEnable = nil
            pendingChoice = nil
        }
    } message: {
        Text(option.warning ?? "Cette option peut affecter le comportement de ton véhicule.")
    }
}

private func refreshStateFromECU() async {
    if isDemoMode {
        readStatusText = "Mode démo : lecture véhicule simulée"
        return
    }
    isReadingState = true
    let state = await uds.readOptionState(for: option)
    isReadingState = false
    readStatusText = state.statusMessage
    if let idx = state.inferredChoiceIndex {
        selectedChoiceIndex = idx
    }
}

private func applyChoice(_ choice: CodingChoice) {
    if isDemoMode {
        showResult = CodingResult(
            optionName: option.name,
            success: true,
            message: "Mode démo : \(choice.label) sélectionné (aucune écriture OBD2)."
        )
        return
    }

    isLoading = true
    showResult = nil

    Task {
        let result = await uds.applyChoice(option, choice: choice)
        await MainActor.run {
            isLoading = false
            if result.success {
                readStatusText = "Appliqué : \(choice.label)"
            }
            showResult = result
        }
    }
}

private func applyOption(enable: Bool) {
    if isDemoMode {
        isEnabled = enable
        showResult = CodingResult(
            optionName: option.name,
            success: true,
            message: "Mode démo : \(option.name) \(enable ? "activée" : "désactivée") (aucune écriture OBD2)."
        )
        return
    }

    isLoading = true
    showResult = nil

    Task {
        let result = await uds.applyOption(option, enable: enable)
        await MainActor.run {
            isLoading = false
            if result.success { isEnabled = enable }
            showResult = result
        }
    }
}
}