import SwiftUI
import CoreBluetooth

struct ConnectionView: View {
    @EnvironmentObject var ble: BLEManager
    @EnvironmentObject var elm: ELMManager

    var onConnected: () -> Void
    var onDemoMode: () -> Void

    @State private var isInitializing = false
    @State private var initError: String? = nil
    @State private var showDemoInfo = false

    private var isScanning: Bool {
        if case .scanning = ble.state { return true }
        return false
    }

    var body: some View {
        ZStack {
            // Fond dégradé
            LinearGradient(
                colors: [Color(.systemBackground), Color.blue.opacity(0.05)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {

                // Header
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(Color.blue.opacity(0.12))
                            .frame(width: 100, height: 100)
                        Image(systemName: "car.fill")
                            .font(.system(size: 48, weight: .semibold))
                            .foregroundStyle(
                                LinearGradient(colors: [.blue, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                    }
                    VStack(spacing: 4) {
                        Text("VagCoder")
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                        Text("Diagnostic & Codage VAG")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.top, 40)
                .padding(.bottom, 32)

                // Bloc appareils
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label("Adaptateurs OBD2 trouvés", systemImage: "antenna.radiowaves.left.and.right")
                            .font(.headline)
                        Spacer()
                        if isScanning {
                            ProgressView()
                                .scaleEffect(0.8)
                        }
                    }
                    .padding(.horizontal)

                    if ble.discoveredDevices.isEmpty {
                        EmptyDeviceView(state: ble.state)
                            .padding(.horizontal)
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 10) {
                                ForEach(ble.discoveredDevices, id: \.identifier) { device in
                                    DeviceRow(device: device, isConnecting: isInitializing) {
                                        connectTo(device)
                                    }
                                    .padding(.horizontal)
                                }
                            }
                        }
                    }
                }

                // Erreur
                if let error = initError {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                    .padding(12)
                    .background(Color.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                    .padding(.horizontal)
                    .padding(.top, 8)
                }

                Spacer()

                // Boutons bas
                VStack(spacing: 12) {
                    // Scan BLE
                    Button(action: {
                        initError = nil
                        ble.startScan()
                    }) {
                        HStack(spacing: 10) {
                            Image(systemName: "antenna.radiowaves.left.and.right")
                                .symbolEffect(.pulse, options: .repeating, isActive: isScanning)
                            Text(scanButtonTitle)
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            LinearGradient(colors: [.blue, .cyan.opacity(0.8)], startPoint: .leading, endPoint: .trailing),
                            in: RoundedRectangle(cornerRadius: 16)
                        )
                        .foregroundStyle(.white)
                        .shadow(color: .blue.opacity(0.3), radius: 8, y: 4)
                    }
                    .disabled(isInitializing)

                    // Mode Démo
                    Button(action: { showDemoInfo = true }) {
                        HStack(spacing: 8) {
                            Image(systemName: "play.rectangle.fill")
                            Text("Mode Démo (sans voiture)")
                                .font(.subheadline.weight(.medium))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
                        .foregroundStyle(.primary)
                    }
                    .disabled(isInitializing)
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
        }
        .alert("Mode Démo", isPresented: $showDemoInfo) {
            Button("T-Roc 2019 MIB2") { onDemoMode() }
            Button("Annuler", role: .cancel) {}
        } message: {
            Text("Le mode démo simule une T-Roc 2019 avec toutes les options disponibles. Aucune modification réelle ne sera effectuée sur un véhicule.")
        }
    }

    var scanButtonTitle: String {
        switch ble.state {
        case .scanning:   return "Scan en cours..."
        case .connecting: return "Connexion..."
        default:          return "Scanner les appareils Bluetooth"
        }
    }

    func connectTo(_ device: CBPeripheral) {
        ble.connect(to: device)
        isInitializing = true
        initError = nil
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            do {
                try await elm.initialize()
                await MainActor.run {
                    isInitializing = false
                    onConnected()
                }
            } catch {
                await MainActor.run {
                    isInitializing = false
                    initError = "Erreur : \(error.localizedDescription)"
                }
            }
        }
    }
}

// MARK: - Vide
struct EmptyDeviceView: View {
    let state: BLEState
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "cable.connector.slash")
                .font(.system(size: 36))
                .foregroundStyle(.secondary)
            if case .scanning = state {
                Text("Recherche en cours...")
                    .foregroundStyle(.secondary)
            } else {
                Text("Aucun adaptateur OBD2 trouvé")
                    .font(.body.weight(.medium))
                Text("Branche l'adaptateur dans le port OBD2 sous le tableau de bord et mets le contact.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Ligne appareil
struct DeviceRow: View {
    let device: CBPeripheral
    let isConnecting: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.blue.opacity(0.12))
                        .frame(width: 44, height: 44)
                    Image(systemName: "cable.connector")
                        .foregroundStyle(.blue)
                        .font(.body.weight(.semibold))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(device.name ?? "Appareil inconnu")
                        .font(.body.weight(.semibold))
                    Text(device.identifier.uuidString.prefix(8) + "...")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if isConnecting {
                    ProgressView().scaleEffect(0.8)
                } else {
                    Image(systemName: "chevron.right")
                        .foregroundStyle(.secondary)
                        .font(.caption.weight(.semibold))
                }
            }
            .padding(14)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .disabled(isConnecting)
    }
}
```[cite: 2, 4]

Veux-tu aussi m'envoyer `UDSManager.swift` et `OptionToggleView.swift` pour que je te les renvoie complets et corrigés ?