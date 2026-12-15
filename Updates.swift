import AppKit
import SwiftUI
import Sparkle
import Combine

@MainActor final class Updates: ObservableObject {
    static let shared = Updates()
    let controller = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
    var updater: SPUUpdater { controller.updater }
    @Published private(set) var ready = false
    @Published private(set) var checks = false
    @Published private(set) var downloads = false

    private init() {
        updater.publisher(for: \.canCheckForUpdates).receive(on: RunLoop.main).assign(to: &$ready)
        updater.publisher(for: \.automaticallyChecksForUpdates).receive(on: RunLoop.main).assign(to: &$checks)
        updater.publisher(for: \.automaticallyDownloadsUpdates).receive(on: RunLoop.main).assign(to: &$downloads)
    }
    func check() {
        guard updater.canCheckForUpdates else { return }
        controller.checkForUpdates(nil)
    }
}

struct UpdateMenu: View {
    @ObservedObject private var updates = Updates.shared
    var body: some View {
        Menu("Aggiornamenti") {
            Button("Cerca aggiornamenti…") { updates.check() }.disabled(!updates.ready)
            Divider()
            Toggle("Controlla ogni giorno", isOn: Binding(
                get: { updates.checks }, set: { updates.updater.automaticallyChecksForUpdates = $0 }))
            Toggle("Installa alla chiusura", isOn: Binding(
                get: { updates.downloads }, set: { updates.updater.automaticallyDownloadsUpdates = $0 }))
                .disabled(!updates.checks)
        }.menuStyle(.borderlessButton).fixedSize()
    }
}
