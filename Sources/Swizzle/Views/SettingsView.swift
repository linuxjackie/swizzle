import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var appState: AppState

    private let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"

    var body: some View {
        TabView {
            generalSettings
                .tabItem {
                    Label("General", systemImage: "gearshape")
                }

            monitoringSettings
                .tabItem {
                    Label("Monitoring", systemImage: "eye")
                }

            aboutSettings
                .tabItem {
                    Label("About", systemImage: "info.circle")
                }
        }
        .frame(width: 450, height: 300)
    }

    private var generalSettings: some View {
        Form {
            Section {
                Toggle("Start at login", isOn: .constant(false))
                    .disabled(true)
                    .help("Coming soon")

                Toggle("Show menu bar icon", isOn: .constant(true))
                    .disabled(true)

                Picker("Log retention", selection: .constant(1000)) {
                    Text("100 entries").tag(100)
                    Text("500 entries").tag(500)
                    Text("1000 entries").tag(1000)
                    Text("5000 entries").tag(5000)
                }
            }

            Section {
                Button("Export Rules...") {
                    exportRules()
                }

                Button("Import Rules...") {
                    importRules()
                }
            }
        }
        .padding()
        .formStyle(.grouped)
    }

    private var monitoringSettings: some View {
        Form {
            Section {
                Picker("Default latency", selection: .constant(1.0)) {
                    Text("0.5 seconds").tag(0.5)
                    Text("1 second").tag(1.0)
                    Text("2 seconds").tag(2.0)
                    Text("5 seconds").tag(5.0)
                }

                Toggle("Ignore hidden files", isOn: .constant(true))
                    .disabled(true)

                Toggle("Process existing files on add", isOn: .constant(false))
                    .disabled(true)
            }

            Section {
                Text("Monitoring Status:")
                    .font(.caption)
                    .foregroundColor(.secondary)

                HStack {
                    Text("Active monitors:")
                    Spacer()
                    Text("\(appState.folderRuleSets.filter(\.isWatching).count)")
                        .fontWeight(.semibold)
                }

                HStack {
                    Text("Files processed:")
                    Spacer()
                    Text("\(appState.logEntries.count)")
                        .fontWeight(.semibold)
                }
            }
        }
        .padding()
        .formStyle(.grouped)
    }

    private var aboutSettings: some View {
        VStack(spacing: 16) {
            Image(systemName: "arrow.triangle.swap")
                .font(.system(size: 48))
                .foregroundColor(.accentColor)

            Text("Swizzle")
                .font(.title)
                .fontWeight(.bold)

            Text("Version \(version)")
                .font(.caption)
                .foregroundColor(.secondary)

            Text("Open-source automated file organization for macOS.\nAn alternative to Hazel.")
                .multilineTextAlignment(.center)
                .font(.body)
                .foregroundColor(.secondary)

            Divider()

            HStack(spacing: 20) {
                Button("Report Issue") {
                    if let url = URL(string: "https://github.com/swizzle-app/swizzle/issues") {
                        NSWorkspace.shared.open(url)
                    }
                }
                .buttonStyle(.link)

                Button("Website") {
                    if let url = URL(string: "https://github.com/swizzle-app/swizzle") {
                        NSWorkspace.shared.open(url)
                    }
                }
                .buttonStyle(.link)
            }

            Text("MIT License")
                .font(.caption2)
                .foregroundColor(.tertiary)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func exportRules() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "Swizzle-Rules.json"
        panel.message = "Export your folder rules"

        panel.begin { response in
            if response == .OK, let url = panel.url {
                do {
                    let data = try appState.persistence.exportRuleSets()
                    try data.write(to: url, options: .atomic)
                } catch {
                    let alert = NSAlert()
                    alert.messageText = "Export Failed"
                    alert.informativeText = error.localizedDescription
                    alert.alertStyle = .warning
                    alert.runModal()
                }
            }
        }
    }

    private func importRules() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.message = "Import rules from file"

        panel.begin { response in
            if response == .OK, let url = panel.url {
                do {
                    let data = try Data(contentsOf: url)
                    let count = try appState.persistence.importRuleSets(from: data)

                    appState.folderRuleSets = (try? appState.persistence.loadFolderRuleSets()) ?? []

                    let alert = NSAlert()
                    alert.messageText = "Import Successful"
                    alert.informativeText = "Imported \(count) folder rule set(s)."
                    alert.alertStyle = .informational
                    alert.runModal()
                } catch {
                    let alert = NSAlert()
                    alert.messageText = "Import Failed"
                    alert.informativeText = error.localizedDescription
                    alert.alertStyle = .warning
                    alert.runModal()
                }
            }
        }
    }
}
