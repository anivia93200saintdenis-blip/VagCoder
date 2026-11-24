import SwiftUI

// MARK: - Ligne d'une option avec toggle
struct OptionToggleRow: View {
    @EnvironmentObject var uds: UDSManager

    let option: CodingOption

    @State private var isEnabled = false
    @State private var isLoading = false
    @State private var showConfirm = false
    @State private var showResult: CodingResult? = nil
    @State private var showWarning = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 14) {

                // Icône catégorie
                Text(option.category.rawValue.prefix(2))
                    .font(.title2)
                    .frame(width: 44, height: 44)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))

                // Nom + description
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(option.name)
                            .font(.body.weight(.medium))
                            .lineLimit(2)
                        if option.isRisky {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                                .font(.caption)
                        }
                    }
                    Text(option.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                Spacer()

                // Toggle ou spinner
                if isLoading {
                    ProgressView()
                        .scaleEffect(0.9)
                } else {
                    Toggle("", isOn: Binding(
                        get: { isEnabled },
                        set: { newValue in
                            if option.isRisky && newValue {
                                // Afficher avertissement avant d'activer une option risquée
                                showWarning = true
                            } else {
                                applyOption(enable: newValue)
                            }
                        }
                    ))
                    .labelsHidden()
                    .tint(.blue)
                }
            }
            .padding(14)

            // Résultat de l'opération
            if let result = showResult {
                HStack(spacing: 6) {
                    Image(systemName: result.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(result.success ? .green : .red)
                    Text(result.message)
                        .font(.caption)
                        .foregroundStyle(result.success ? .green : .red)
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
        // Avertissement option risquée
        .alert("⚠️ Attention", isPresented: $showWarning) {
            Button("Annuler", role: .cancel) {}
            Button("Activer quand même", role: .destructive) {
                applyOption(enable: true)
            }
        } message: {
            Text(option.warning ?? "Cette option peut affecter le comportement de ton véhicule.")
        }
    }

    func applyOption(enable: Bool) {
        isLoading = true
        showResult = nil

        Task {
            do {
                let result = try await uds.applyOption(option, enable: enable)
                await MainActor.run {
                    isLoading = false
                    isEnabled = enable
                    showResult = result
                    // On cache le résultat après 3 secondes
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                        withAnimation {
                            showResult = nil
                        }
                    }
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    // On remet le toggle à l'état précédent en cas d'erreur
                    showResult = CodingResult(
                        optionName: option.name,
                        success: false,
                        message: "❌ \(error.localizedDescription)"
                    )
                    DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                        withAnimation {
                            showResult = nil
                        }
                    }
                }
            }
        }
    }
}
