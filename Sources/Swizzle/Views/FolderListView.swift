import SwiftUI
import UniformTypeIdentifiers

struct FolderListView: View {
    @EnvironmentObject var appState: AppState
    @State private var isShowingFolderPicker = false
    @State private var isDropTargeted = false

    var body: some View {
        VStack(spacing: 0) {
            List(selection: $appState.selectedFolderId) {
                ForEach(appState.folderRuleSets) { folderRuleSet in
                    FolderRow(folderRuleSet: folderRuleSet)
                        .tag(folderRuleSet.id)
                        .contextMenu {
                            Button("Remove Folder") {
                                appState.removeFolder(id: folderRuleSet.id)
                            }

                            Divider()

                            Button(folderRuleSet.isWatching ? "Pause Monitoring" : "Resume Monitoring") {
                                appState.toggleWatching(for: folderRuleSet.id)
                            }

                            Button(folderRuleSet.includeSubfolders ? "Exclude Subfolders" : "Include Subfolders") {
                                appState.toggleSubfolders(for: folderRuleSet.id)
                            }
                        }
                }
                .onDelete { indexSet in
                    for index in indexSet {
                        appState.removeFolder(id: appState.folderRuleSets[index].id)
                    }
                }
                .onMove { source, destination in
                }
            }
            .listStyle(.sidebar)

            Divider()

            HStack {
                Button(action: { isShowingFolderPicker = true }) {
                    Label("Add Folder", systemImage: "plus")
                }
                .buttonStyle(.borderless)
                .padding(.leading, 8)

                Spacer()
            }
            .padding(.vertical, 6)
        }
        .frame(minWidth: 220)
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            handleDrop(providers: providers)
        }
        .sheet(isPresented: $isShowingFolderPicker) {
            FolderPickerView { url in
                appState.addFolder(path: url.path)
                isShowingFolderPicker = false
            }
        }
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        for provider in providers {
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { data, error in
                guard let data = data as? Data,
                      let url = URL(dataRepresentation: data, relativeTo: nil) else { return }

                var isDirectory: ObjCBool = false
                if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory), isDirectory.boolValue {
                    Task { @MainActor in
                        appState.addFolder(path: url.path)
                    }
                }
            }
        }
        return true
    }
}

struct FolderRow: View {
    @EnvironmentObject var appState: AppState
    let folderRuleSet: FolderRuleSet

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: folderRuleSet.isWatching ? "folder.fill" : "folder.slash")
                .foregroundColor(folderRuleSet.isWatching ? .accentColor : .secondary)

            VStack(alignment: .leading, spacing: 2) {
                Text(folderRuleSet.displayName)
                    .font(.body)
                    .lineLimit(1)

                Text(folderRuleSet.folderPath)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()

            if folderRuleSet.isWatching {
                Circle()
                    .fill(Color.green)
                    .frame(width: 6, height: 6)
            }

            Text("\(folderRuleSet.rules.count)")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.secondary.opacity(0.1))
                )
        }
        .padding(.vertical, 2)
    }
}

struct FolderPickerView: View {
    let onSelect: (URL) -> Void
    @State private var selectedURL: URL?
    @State private var isShowingPanel = false

    var body: some View {
        VStack(spacing: 16) {
            Text("Select a Folder to Watch")
                .font(.headline)

            Button("Choose Folder...") {
                isShowingPanel = true
            }
            .buttonStyle(.borderedProminent)

            if let url = selectedURL {
                Text(url.path)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack {
                Button("Cancel") {
                    onSelect(URL(fileURLWithPath: ""))
                }
                .keyboardShortcut(.escape)

                Button("Add") {
                    if let url = selectedURL {
                        onSelect(url)
                    }
                }
                .keyboardShortcut(.return)
                .disabled(selectedURL == nil)
            }
        }
        .padding()
        .frame(width: 350, height: 200)
        .fileImporter(
            isPresented: $isShowingPanel,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result {
                selectedURL = urls.first
            }
        }
    }
}
