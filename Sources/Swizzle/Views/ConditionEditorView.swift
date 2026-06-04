import SwiftUI

struct ConditionEditorView: View {
    @Binding var condition: RuleCondition
    var onDelete: () -> Void

    @State private var showValueHint = false

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "line.3.horizontal.decrease")
                .font(.caption)
                .foregroundColor(.secondary)
                .help("Drag to reorder")

            Picker("", selection: $condition.type) {
                ForEach(ConditionType.allCases) { type in
                    Text(type.description).tag(type)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .frame(width: 140)

            Picker("", selection: $condition.operator) {
                ForEach(condition.type.supportedOperators) { op in
                    Text(op.description).tag(op)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .frame(width: 140)

            HStack(spacing: 4) {
                TextField(valuePlaceholder, text: $condition.value)
                    .textFieldStyle(.roundedBorder)
                    .font(.body.monospacedDigit())
                    .help(valueHelp)

                if condition.operator.requiresSecondValue {
                    Text("and")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    TextField("max", text: Binding(
                        get: { condition.secondValue ?? "" },
                        set: { condition.secondValue = $0 }
                    ))
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 80)
                    .font(.body.monospacedDigit())
                }
            }

            Button(action: onDelete) {
                Image(systemName: "trash")
                    .foregroundColor(.red)
            }
            .buttonStyle(.borderless)
            .help("Remove condition")
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color(NSColor.controlBackgroundColor))
        )
    }

    private var valuePlaceholder: String {
        switch condition.type {
        case .name: return "filename or pattern"
        case .fileExtension: return "txt, pdf, jpg..."
        case .size: return "bytes"
        case .dateCreated, .dateModified, .dateLastOpened:
            return "2024-01-01 or 86400s"
        case .kind: return "image, document, video..."
        case .tag: return "tag name"
        case .contents: return "text to find"
        }
    }

    private var valueHelp: String {
        switch condition.type {
        case .size:
            return "Enter size in bytes. Suffixes: KB, MB, GB"
        case .dateCreated, .dateModified, .dateLastOpened:
            if condition.operator == .isWithin {
                return "Enter seconds, e.g. 3600 for 1 hour"
            }
            return "Enter date (YYYY-MM-DD) or ISO 8601"
        default:
            return ""
        }
    }
}
