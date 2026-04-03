import AppKit
import SwiftUI

@main
struct PM2GUIApp: App {
    private static let mainWindowID = "main"

    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var model: AppModel
    @State private var menuBarModel: MenuBarModel

    init() {
        let sharedRepository = PM2Repository()
        let appModel = AppModel(repository: sharedRepository)
        let menuBarModel = MenuBarModel(
            settingsProvider: {
                appModel.settings
            },
            repository: sharedRepository,
            fetchDiagnostics: {
                let settings = await MainActor.run { appModel.settings }
                return try await sharedRepository.fetchEnvironmentDiagnostics(settings: settings)
            },
            fetchProcesses: {
                let settings = await MainActor.run { appModel.settings }
                return try await sharedRepository.fetchProcesses(settings: settings)
            },
            openMainWindow: {
                appModel.openMainWindowFromMenuBar()
            },
            openSettings: {
                appModel.openSettingsFromMenuBar()
            },
            openLogs: { processID in
                appModel.openLogsFromMenuBar(for: processID)
            }
        )

        _model = State(initialValue: appModel)
        _menuBarModel = State(initialValue: menuBarModel)
    }

    var body: some Scene {
        Window("PM2GUI", id: Self.mainWindowID) {
            ContentView()
                .environment(model)
                .task {
                    await model.start()
                }
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 1220, height: 760)

        MenuBarExtra {
            MenuBarExtraView(model: menuBarModel)
        } label: {
            Image(systemName: "server.rack")
                .symbolRenderingMode(.monochrome)
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
}
