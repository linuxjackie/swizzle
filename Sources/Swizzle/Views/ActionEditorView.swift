import SwiftUI

struct ActionEditorView: View {
    @Binding var action: RuleAction
    var onDelete: () -> Void
    var onMoveUp: (() -> Void)?
    var onMoveDown: (() -> Void)?

    @State private var isShowingFilePicker = false

    var body: some View {
        HStack(spacing: 8) {
            VStack(spacing: 2) {
                if let onMoveUp = onMoveUp {
                    Button(action: onMoveUp) {
                        Image(systemName: "chevron.up")
                            .font(.caption)
                    }
                    .buttonStyle(.borderless)
                }
                if let onMoveDown = onMoveDown {
                    Button(action: onMoveDown) {
                        Image(systemName: "chevron.down")
                            .font(.caption)
                    }
                    .buttonStyle(.borderless)
                }
            }
            .frame(width: 16)

            Picker("", selection: $action.type) {
                ForEach(ActionType.allCases) { type in
                    Text(type.description).tag(type)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .frame(width: 150)

            if action.type.requiresPath {
                HStack(spacing: 4) {
                    TextField(action.type.placeholder, text: $action.value)
                        .textFieldStyle(.roundedBorder)
                        .font(.body.monospacedDigit())

                    if action.type == .moveTo || action.type == .copyTo || action.type == .openWith || action.type == .runScript {
                        Button(action: { isShowingFilePicker = true }) {
                            Image(systemName: "folder.browse")
                        }
                        .buttonStyle(.borderless)
                        .help("Browse...")
                    }
                }
            }

            Toggle(isOn: $action.shouldStopProcessing) {
                Text("Stop")
                    .font(.caption)
            }
            .toggleStyle(.checkbox)
            .help("Stop processing further rules after this action")
            .controlSize(.small)

            Button(action: onDelete) {
                Image(systemName: "trash")
                    .foregroundColor(.red)
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color(NSColor.controlBackgroundColor))
        )
        .fileImporter(
            isPresented: $isShowingFilePicker,
            allowedContentTypes: action.type == .runScript ? [.unixExecutable] : (action.type == .openWith ? [.applicationBundle] : [.folder]),
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                action.value = url.path
            }
        }
    }
}
