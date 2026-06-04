import SwiftUI

struct LogView: View {
    @EnvironmentObject var appState: AppState
    @State private var filterText: String = ""
    @State private var showOnlyErrors: Bool = false

    var filteredEntries: [RuleLogEntry] {
        var entries = appState.logEntries

        if showOnlyErrors {
            entries = entries.filter { !$0.success }
        }

        if !filterText.isEmpty {
            entries = entries.filter { entry in
                entry.fileName.localizedCaseInsensitiveContains(filterText) ||
                entry.ruleName.localizedCaseInsensitiveContains(filterText) ||
                entry.folderPath.localizedCaseInsensitiveContains(filterText) ||
                entry.actionDescription.localizedCaseInsensitiveContains(filterText)
            }
        }

        return entries.sorted { $0.timestamp > $1.timestamp }
    }

    var body: some View {
        VStack(spacing: 0) {
            headerView

            Divider()

            if filteredEntries.isEmpty {
                emptyState
            } else {
                logEntriesList
            }
        }
    }

    private var headerView: some View {
        HStack {
            Text("Activity Log")
                .font(.title3)
                .fontWeight(.semibold)

            Spacer()

            HStack(spacing: 8) {
                Toggle(isOn: $showOnlyErrors) {
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.orange)
                        Text("Errors only")
                    }
                    .font(.caption)
                }
                .toggleStyle(.checkbox)
                .controlSize(.small)

                TextField("Filter...", text: $filterText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 160)
                    .font(.caption)

                Button(action: { appState.clearLog() }) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
                .help("Clear log")
                .disabled(appState.logEntries.isEmpty)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()

            Image(systemName: "list.bullet.rectangle")
                .font(.system(size: 40))
                .foregroundColor(.secondary)

            Text("No Log Entries")
                .font(.title3)
                .foregroundColor(.secondary)

            if showOnlyErrors {
                Text("No errors recorded.")
                    .foregroundColor(.secondary)
            } else {
                Text("Activity from file organization rules\nwill appear here.")
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var logEntriesList: some View {
        List(filteredEntries) { entry in
            LogEntryRow(entry: entry)
        }
        .listStyle(.inset)
    }
}

struct LogEntryRow: View {
    let entry: RuleLogEntry

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: entry.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(entry.success ? .green : .red)
                .font(.title3)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(entry.fileName)
                        .fontWeight(.medium)
                        .lineLimit(1)

                    Text("→")
                        .foregroundColor(.secondary)

                    Text(entry.actionDescription)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
                .font(.callout)

                HStack(spacing: 12) {
                    Label(entry.ruleName, systemImage: "arrow.triangle.branch")
                        .font(.caption)

                    Label(entry.folderPath, systemImage: "folder")
                        .font(.caption)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .foregroundColor(.secondary)

                if let error = entry.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.red)
                        .padding(4)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.red.opacity(0.05))
                        )
                }

                Text(entry.formattedTimestamp)
                    .font(.caption2)
                    .foregroundColor(.tertiary)
            }

            Spacer()
        }
        .padding(.vertical, 4)
    }
}
