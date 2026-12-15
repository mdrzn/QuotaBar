import AppKit
import SwiftUI
import Sparkle
import Combine

@MainActor final class Updates: NSObject, ObservableObject, SPUUpdaterDelegate {
    static let shared = Updates()
    lazy var controller = SPUStandardUpdaterController(startingUpdater: false, updaterDelegate: self, userDriverDelegate: nil)
    var updater: SPUUpdater { controller.updater }
    @Published private(set) var ready = false
    @Published private(set) var checks = false
    @Published private(set) var downloads = false

    private override init() {
        super.init()
        controller.startUpdater()
        updater.publisher(for: \.canCheckForUpdates).receive(on: RunLoop.main).assign(to: &$ready)
        updater.publisher(for: \.automaticallyChecksForUpdates).receive(on: RunLoop.main).assign(to: &$checks)
        updater.publisher(for: \.automaticallyDownloadsUpdates).receive(on: RunLoop.main).assign(to: &$downloads)
    }

    private let restart = IdleRestart()
    private var safeToRelaunch: Bool {
        guard let app = NSApp.delegate as? Controller else { return false }
        return !app.pop.isShown && !app.model.busy
    }

    // Sparkle supplies this callback only after staging an automatic update.
    func updater(_ updater: SPUUpdater, willInstallUpdateOnQuit item: SUAppcastItem,
                 immediateInstallationBlock install: @escaping () -> Void) -> Bool {
        guard IdleRestart.enabled else { return false }
        restart.schedule(when: { [weak self] in
            guard let self else { return false }
            return self.updater.automaticallyChecksForUpdates
                && self.updater.automaticallyDownloadsUpdates && self.safeToRelaunch
        }, install: install)
        return true
    }

    func updater(_ updater: SPUUpdater, didAbortWithError error: Error) {
        restart.cancel()
    }

    func check() {
        guard updater.canCheckForUpdates else { return }
        controller.checkForUpdates(nil)
    }
}

struct UpdateMenu: View {
    @AppStorage("restartWhenIdle") private var restartWhenIdle = true
    @ObservedObject private var updates = Updates.shared
    var body: some View {
        Menu("Aggiornamenti") {
            Button("Cerca aggiornamenti…") { updates.check() }.disabled(!updates.ready)
            Divider()
            Toggle("Controlla ogni giorno", isOn: Binding(
                get: { updates.checks }, set: { updates.updater.automaticallyChecksForUpdates = $0 }))
            Toggle("Scarica automaticamente", isOn: Binding(
                get: { updates.downloads }, set: { updates.updater.automaticallyDownloadsUpdates = $0 }))
                .disabled(!updates.checks)
            Toggle("Riavvia dopo 30 s di inattività", isOn: $restartWhenIdle)
                .disabled(!updates.checks || !updates.downloads)
        }.menuStyle(.borderlessButton).fixedSize()
    }
}
