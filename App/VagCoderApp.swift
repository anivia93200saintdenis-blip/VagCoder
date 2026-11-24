import SwiftUI

@main
struct VagCoderApp: App {

    // Les managers sont créés une seule fois et partagés dans toute l'app
    @StateObject private var bleManager = BLEManager()
    @StateObject private var elmManager: ELMManager
    @StateObject private var udsManager: UDSManager

    init() {
        let ble = BLEManager()
        let elm = ELMManager(ble: ble)
        let uds = UDSManager(elm: elm)
        _bleManager = StateObject(wrappedValue: ble)
        _elmManager = StateObject(wrappedValue: elm)
        _udsManager = StateObject(wrappedValue: uds)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(bleManager)
                .environmentObject(elmManager)
                .environmentObject(udsManager)
        }
    }
}
