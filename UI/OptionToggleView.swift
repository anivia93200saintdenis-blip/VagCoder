import SwiftUI

// MARK: - Vue détail / activation d'une option
struct OptionToggleView: View {
    @EnvironmentObject var uds: UDSManager

    let option: CodingOption
    var isDemoMode: Bool = false

    @State private var isEnabled = false
    @State private var isLoading = false
    @State private var showWarning = false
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

                if isLoading {
                    HStack {
                        Text("Traitement en cours...")
                            .foregroundStyle(.secondary)
                        Spacer()
                        ProgressView()
                    }
                } else {
                    Toggle("Activer l'option", isOn: Binding(
                        get: { isEnabled },
                        set: { newValue in
                            if option.isRisky && newValue {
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
        .alert("Attention", isPresented: $showWarning) {
            Button("Annuler", role: .cancel) {}
            Button("Activer quand même", role: .destructive) {
                applyOption(enable: true)
            }
        } message: {
            Text(option.warning ?? "Cette option peut affecter le comportement de ton véhicule.")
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
            do {
                let result = try await uds.applyOption(option, enable: enable)
                await MainActor.run {
                    isLoading = false
                    isEnabled = enable
                    showResult = result
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    showResult = CodingResult(
                        optionName: option.name,
                        success: false,
                        message: error.localizedDescription
                    )
                }
            }
        }
    }
}