import SwiftUI

struct MenuBarView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerSection

            Divider()

            monitoredFoldersSection

            Divider()

            quickActionsSection

            Divider()

            bottomSection
        }
        .frame(width: 260)
        .padding(.vertical, 4)
    }

    private var headerSection: some View {
        HStack {
            Image(systemName: "arrow.triangle.swap")
                .font(.title3)
            Text("Swizzle")
                .font(.headline)
            Spacer()
            Circle()
                .fill(appState.isMonitoringActive ? Color.green : Color.red)
                .frame(width: 8, height: 8)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private var monitoredFoldersSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Monitored Folders")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.horizontal, 12)
                .padding(.top, 6)

            if appState.folderRuleSets.isEmpty {
                Text("No folders added")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
            } else {
                ForEach(appState.folderRuleSets) { folder in
                    HStack {
                        Image(systemName: folder.isWatching ? "folder.fill" : "folder.slash")
                            .foregroundColor(folder.isWatching ? .accentColor : .secondary)
                            .font(.caption)

                        Text(folder.displayName)
                            .font(.caption)
                            .lineLimit(1)

                        Spacer()

                        Text("\(folder.rules.filter(\.isEnabled).count) rule(s)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 2)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Quick Actions")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.horizontal, 12)
                .padding(.top, 4)

            Button {
                NSApp.activate(ignoringOtherApps: true)
                appState.selectedView = .folders
            } label: {
                Label("Open Swizzle", systemImage: "arrow.triangle.swap")
                    .font(.caption)
            }
            .buttonStyle(.menuButton)
            .padding(.horizontal, 8)

            Button {
                if let appDelegate = NSApplication.shared.delegate as? SwizzleAppDelegate {
                    appDelegate.promptAddFolder()
                }
            } label: {
                Label("Add Folder...", systemImage: "folder.badge.plus")
                    .font(.caption)
            }
            .buttonStyle(.menuButton)
            .padding(.horizontal, 8)

            Button {
                appState.selectedView = .log
                NSApp.activate(ignoringAppKeys: true)
            } label: {
                Label("Activity Log", systemImage: "list.bullet.rectangle")
                    .font(.caption)
            }
            .buttonStyle(.menuButton)
            .padding(.horizontal, 8)
        }
        .padding(.vertical, 4)
    }

    private var bottomSection: some View {
        HStack {
            Button {
                NSApp.activate(ignoringOtherApps: true)
                appState.showSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.title3)
            }
            .buttonStyle(.borderless)
            .help("Settings")

            Spacer()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .font(.caption)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }
}
