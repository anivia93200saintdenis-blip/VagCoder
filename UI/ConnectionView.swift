import SwiftUI
import CoreBluetooth

struct ConnectionView: View {
    @EnvironmentObject var ble: BLEManager
    @EnvironmentObject var elm: ELMManager

    var onConnected: () -> Void

    @State private var isInitializing = false
    @State private var initError: String? = nil

    var body: some View {
        VStack(spacing: 32) {

            // Logo / Icône
            VStack(spacing: 12) {
                Image(systemName: "car.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.blue)
                Text("VagCoder")
                    .font(.largeTitle.bold())
                Text("Diagnostic & Codage VAG")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 40)

            Divider()

            // Liste des appareils trouvés
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Adaptateurs OBD2 trouvés")
                        .font(.headline)
                    Spacer()
                    if case .scanning = ble.state {
                        ProgressView()
                            .scaleEffect(0.8)
                    }
                }

                if ble.discoveredDevices.isEmpty {
                    VStack(spacing: 8) {
                        if case .scanning = ble.state {
                            Text("Recherche en cours...")
                                .foregroundStyle(.secondary)
                        } else {
                            Text("Aucun appareil trouvé.")
                                .foregroundStyle(.secondary)
                            Text("Assure-toi que l'adaptateur est branché dans le port OBD de ta voiture et que le contact est mis.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
                } else {
                    ForEach(ble.discoveredDevices, id: \.identifier) { device in
                        DeviceRow(device: device) {
                            connectTo(device)
                        }
                    }
                }
            }
            .padding(.horizontal)

            // Erreur d'initialisation
            if let error = initError {
                HStack {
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

            Spacer()

            // Bouton scan
            Button(action: {
                initError = nil
                ble.startScan()
            }) {
                HStack {
                    Image(systemName: "antenna.radiowaves.left.and.right")
                    Text(scanButtonTitle)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(.blue, in: RoundedRectangle(cornerRadius: 14))
                .foregroundStyle(.white)
                .font(.headline)
            }
            .padding(.horizontal)
            .padding(.bottom, 32)
            .disabled(isInitializing)
        }
    }

    var scanButtonTitle: String {
        switch ble.state {
        case .scanning:    return "Scan en cours..."
        case .connecting:  return "Connexion..."
        default:           return "Scanner les appareils Bluetooth"
        }
    }

    func connectTo(_ device: CBPeripheral) {
        ble.connect(to: device)
        isInitializing = true
        initError = nil

        // On attend la connexion BLE puis on initialise l'ELM327
        Task {
            // Petit délai pour laisser le temps à la connexion BLE de s'établir
            try? await Task.sleep(nanoseconds: 2_000_000_000) // 2s

            do {
                try await elm.initialize()
                await MainActor.run {
                    isInitializing = false
                    onConnected()
                }
            } catch {
                await MainActor.run {
                    isInitializing = false
                    initError = "Erreur d'initialisation : \(error.localizedDescription)"
                }
            }
        }
    }
}

// MARK: - Ligne d'un appareil BLE
struct DeviceRow: View {
    let device: CBPeripheral
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                Image(systemName: "cable.connector")
                    .font(.title2)
                    .foregroundStyle(.blue)
                    .frame(width: 40)

                VStack(alignment: .leading, spacing: 2) {
                    Text(device.name ?? "Appareil inconnu")
                        .font(.body.weight(.medium))
                    Text(device.identifier.uuidString.prefix(8) + "...")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundStyle(.secondary)
                    .font(.caption)
            }
            .padding(14)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}
