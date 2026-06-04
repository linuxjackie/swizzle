import SwiftUI
import AppKit

@main
struct SwizzleApp: App {
    @NSApplicationDelegateAdaptor(SwizzleAppDelegate.self) var appDelegate
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .frame(minWidth: 800, minHeight: 500)
                .onAppear {
                    appDelegate.appState = appState
                }
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified)
        .commands {
            SidebarCommands()

            CommandGroup(replacing: .newItem) {
                Button("Add Folder...") {
                    appDelegate.promptAddFolder()
                }
                .keyboardShortcut("n", modifiers: .command)
            }

            CommandMenu("Rules") {
                Button("New Rule") {
                    appDelegate.promptNewRule()
                }
                .keyboardShortcut("r", modifiers: [.command, .shift])

                Button("Enable/Disable Selected Rule") {
                    appDelegate.promptToggleRule()
                }
                .keyboardShortcut("d", modifiers: .command)
            }

            CommandMenu("View") {
                Button("Activity Log") {
                    appState.selectedView = .log
                }
                .keyboardShortcut("l", modifiers: [.command, .shift])
            }
        }

        Settings {
            SettingsView()
                .environmentObject(appState)
        }

        MenuBarExtra {
            MenuBarView()
                .environmentObject(appState)
        } label: {
            Image(systemName: "arrow.triangle.swap")
        }
    }
}

final class SwizzleAppDelegate: NSObject, NSApplicationDelegate {
    weak var appState: AppState?

    func applicationWillTerminate(_ notification: Notification) {
        appState?.applicationWillTerminate()
    }

    func promptAddFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = "Select a folder to watch for file changes"
        panel.prompt = "Add Folder"

        panel.begin { response in
            if response == .OK, let url = panel.url {
                Task { @MainActor in
                    self.appState?.addFolder(path: url.path)
                }
            }
        }
    }

    func promptNewRule() {
        guard let appState = appState, let folderId = appState.selectedFolderId else {
            NSBeep()
            return
        }
        appState.addRule(to: folderId)
    }

    func promptToggleRule() {
        guard let appState = appState,
              let folderId = appState.selectedFolderId,
              let editingRule = appState.isEditingRule else {
            NSBeep()
            return
        }
        appState.toggleRule(editingRule.id, in: folderId)
    }
}
