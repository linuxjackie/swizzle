import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var sidebarWidth: CGFloat = 220

    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                List(selection: $appState.selectedView) {
                    Label("Folders", systemImage: "folder")
                        .tag(SidebarSelection.folders)
                    Label("Activity Log", systemImage: "list.bullet.rectangle")
                        .tag(SidebarSelection.log)
                }
                .listStyle(.sidebar)
                .frame(minWidth: 180)

                Divider()

                HStack {
                    Text("\(appState.folderRuleSets.count) folder(s)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                    if appState.isMonitoringActive {
                        Image(systemName: "eye.fill")
                            .font(.caption)
                            .foregroundColor(.green)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
        } detail: {
            switch appState.selectedView {
            case .folders:
                FolderContentPanel()
            case .log:
                LogView()
            }
        }
        .navigationTitle("Swizzle")
    }
}

struct FolderContentPanel: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        HSplitView {
            FolderListView()
                .frame(minWidth: 240, idealWidth: 280)

            if let _ = appState.selectedFolderRuleSet {
                RuleListView()
                    .frame(minWidth: 400, idealWidth: 500)
            } else {
                EmptyFolderSelectionView()
            }
        }
    }
}

struct EmptyFolderSelectionView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "folder.badge.plus")
                .font(.system(size: 60))
                .foregroundColor(.secondary)

            Text("No Folder Selected")
                .font(.title2)
                .foregroundColor(.secondary)

            Text("Select a folder from the sidebar\nor add a new folder with ⌘N")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .font(.body)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
