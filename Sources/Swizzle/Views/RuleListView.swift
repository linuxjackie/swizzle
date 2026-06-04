import SwiftUI

struct RuleListView: View {
    @EnvironmentObject var appState: AppState

    var selectedFolder: FolderRuleSet? {
        appState.selectedFolderRuleSet
    }

    var body: some View {
        VStack(spacing: 0) {
            if let folder = selectedFolder {
                folderHeader(folder)

                Divider()

                if folder.rules.isEmpty {
                    emptyRuleState
                } else {
                    ruleList(folder)
                }
            } else {
                EmptyFolderSelectionView()
            }
        }
        .sheet(item: $appState.isEditingRule) { editingRule in
            if let folderId = appState.selectedFolderId {
                RuleEditorView(
                    rule: editingRule,
                    folderId: folderId
                )
                .environmentObject(appState)
                .frame(minWidth: 550, minHeight: 500)
            }
        }
    }

    private func folderHeader(_ folder: FolderRuleSet) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(folder.displayName)
                    .font(.title3)
                    .fontWeight(.semibold)

                Text(folder.folderPath)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .truncationMode(.middle)
                    .lineLimit(1)
            }

            Spacer()

            HStack(spacing: 8) {
                Button {
                    appState.toggleWatching(for: folder.id)
                } label: {
                    Image(systemName: folder.isWatching ? "pause.circle" : "play.circle")
                }
                .help(folder.isWatching ? "Pause monitoring" : "Resume monitoring")

                Button {
                    appState.addRule(to: folder.id)
                } label: {
                    Image(systemName: "plus.circle")
                }
                .help("Add new rule")
            }
            .buttonStyle(.borderless)
            .font(.title3)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var emptyRuleState: some View {
        VStack(spacing: 16) {
            Spacer()

            Image(systemName: "wand.and.stars")
                .font(.system(size: 40))
                .foregroundColor(.secondary)

            Text("No Rules Yet")
                .font(.title3)
                .foregroundColor(.secondary)

            Text("Add a rule to automatically organize\nfiles in this folder.")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)

            Button("Add Rule") {
                if let folderId = selectedFolder?.id {
                    appState.addRule(to: folderId)
                }
            }
            .buttonStyle(.borderedProminent)

            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private func ruleList(_ folder: FolderRuleSet) -> some View {
        List {
            ForEach(folder.rules.sorted(by: { $0.sortOrder < $1.sortOrder })) { rule in
                RuleRowView(
                    rule: rule,
                    folderId: folder.id,
                    isSelected: appState.isEditingRule?.id == rule.id
                )
                .onTapGesture {
                    appState.isEditingRule = rule
                }
            }
            .onDelete { indexSet in
                let sortedRules = folder.rules.sorted(by: { $0.sortOrder < $1.sortOrder })
                for index in indexSet {
                    appState.removeRule(ruleId: sortedRules[index].id, from: folder.id)
                }
            }
            .onMove { source, destination in
                appState.moveRule(from: source, to: destination, in: folder.id)
            }
        }
        .listStyle(.inset)
    }
}

struct RuleRowView: View {
    @EnvironmentObject var appState: AppState
    let rule: Rule
    let folderId: UUID
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 10) {
            Toggle(isOn: Binding(
                get: { rule.isEnabled },
                set: { _ in appState.toggleRule(rule.id, in: folderId) }
            )) {
                EmptyView()
            }
            .toggleStyle(.switch)
            .controlSize(.small)

            VStack(alignment: .leading, spacing: 2) {
                Text(rule.name)
                    .font(.body)
                    .fontWeight(isSelected ? .semibold : .regular)

                Text(rule.summary)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            if rule.conditionMatchMode == .all {
                Text("AND")
                    .font(.caption2)
                    .fontWeight(.bold)
                    .foregroundColor(.blue)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 2)
                    .background(
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.blue.opacity(0.1))
                    )
            } else {
                Text("OR")
                    .font(.caption2)
                    .fontWeight(.bold)
                    .foregroundColor(.orange)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 2)
                    .background(
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.orange.opacity(0.1))
                    )
            }

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .background(isSelected ? Color.accentColor.opacity(0.05) : Color.clear)
        .cornerRadius(6)
        .contextMenu {
            Button("Duplicate") {
                appState.duplicateRule(rule.id, in: folderId)
            }
            Button("Delete") {
                appState.removeRule(ruleId: rule.id, from: folderId)
            }
            Divider()
            Button(rule.isEnabled ? "Disable" : "Enable") {
                appState.toggleRule(rule.id, in: folderId)
            }
        }
    }
}
