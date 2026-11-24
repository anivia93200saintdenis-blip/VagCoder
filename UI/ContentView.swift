import SwiftUI

struct ContentView: View {
    @EnvironmentObject var ble: BLEManager
    @EnvironmentObject var elm: ELMManager
    @EnvironmentObject var uds: UDSManager

    @State private var selectedCar: CarModel? = nil
    @State private var vinInfo: VINInfo? = nil
    @State private var showCarPicker = false
    @State private var currentStep: AppStep = .connect

    enum AppStep {
        case connect      // Connexion BLE
        case identify     // Lecture VIN / choix voiture
        case code         // Options de codage
    }

    var body: some View {
        NavigationStack {
            Group {
                switch currentStep {
                case .connect:
                    ConnectionView(onConnected: {
                        currentStep = .identify
                    })

                case .identify:
                    CarIdentifyView(
                        vinInfo: $vinInfo,
                        selectedCar: $selectedCar,
                        onConfirmed: {
                            currentStep = .code
                        }
                    )

                case .code:
                    if let car = selectedCar {
                        ModuleListView(carModel: car)
                    }
                }
            }
            .navigationTitle("VagCoder")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                // Statut connexion en haut à droite
                ToolbarItem(placement: .topBarTrailing) {
                    ConnectionStatusBadge()
                }

                // Bouton retour si on est sur les options
                if currentStep == .code {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("← Voiture") {
                            currentStep = .identify
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Badge statut connexion
struct ConnectionStatusBadge: View {
    @EnvironmentObject var ble: BLEManager

    var statusColor: Color {
        switch ble.state {
        case .connected:    return .green
        case .connecting:   return .orange
        case .scanning:     return .blue
        default:            return .red
        }
    }

    var statusText: String {
        switch ble.state {
        case .connected:    return "Connecté"
        case .connecting:   return "Connexion..."
        case .scanning:     return "Scan..."
        case .disconnected: return "Déconnecté"
        case .error:        return "Erreur"
        default:            return "..."
        }
    }

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(statusColor)
                .frame(width: 8, height: 8)
            Text(statusText)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(.regularMaterial, in: Capsule())
    }
}

#Preview {
    ContentView()
        .environmentObject(BLEManager())
        .environmentObject(ELMManager(ble: BLEManager()))
        .environmentObject(UDSManager(elm: ELMManager(ble: BLEManager())))
}
