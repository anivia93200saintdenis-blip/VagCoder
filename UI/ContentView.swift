import SwiftUI

struct ContentView: View {
    @EnvironmentObject var ble: BLEManager
    @EnvironmentObject var elm: ELMManager
    @EnvironmentObject var uds: UDSManager

    @State private var selectedCar: CarModel? = nil
    @State private var vinInfo: VINInfo? = nil
    @State private var showCarPicker = false
    @State private var currentStep: AppStep = .connect
    @State private var isDemoMode = false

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
                    ConnectionView(
                        onConnected: {
                            isDemoMode = false
                            currentStep = .identify
                        },
                        onDemoMode: {
                            isDemoMode = true
                            selectedCar = .tRoc2019_MIB2
                            currentStep = .code
                        }
                    )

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
                        ModuleListView(carModel: car, isDemoMode: isDemoMode)
                    }
                }
            }
            .navigationTitle("VagCoder")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    ConnectionStatusBadge()
                }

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

    private var isScanning: Bool {
        if case .scanning = ble.state { return true }
        return false
    }

    private var isConnecting: Bool {
        if case .connecting = ble.state { return true }
        return false
    }

    private var isConnected: Bool {
        if case .connected = ble.state { return true }
        return false
    }

    var statusColor: Color {
        if isConnected { return .green }
        if isConnecting { return .orange }
        if isScanning { return .blue }
        return .red
    }

    var statusText: String {
        if isConnected { return "Connecté" }
        if isConnecting { return "Connexion..." }
        if isScanning { return "Scan..." }
        return "Déconnecté"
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