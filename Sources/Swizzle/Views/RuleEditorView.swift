import SwiftUI

struct RuleEditorView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    @State var rule: Rule
    let folderId: UUID

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                ruleNameSection
                conditionsSection
                matchModeSection
                delaySection
                actionsSection
            }
            .padding()
        }
        .frame(minWidth: 550, minHeight: 500)
        .background(Color(NSColor.controlBackgroundColor))
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    appState.updateRule(rule, in: folderId)
                    dismiss()
                }
                .keyboardShortcut(.return)
            }
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.escape)
            }
        }
    }

    private var ruleNameSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Rule Name", systemImage: "pencil")
                .font(.headline)

            TextField("Enter rule name", text: $rule.name)
                .textFieldStyle(.roundedBorder)
        }
    }

    private var conditionsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Conditions", systemImage: "line.3.horizontal.decrease.circle")
                    .font(.headline)

                Spacer()

                Button(action: addCondition) {
                    Image(systemName: "plus.circle")
                }
                .buttonStyle(.borderless)
                .help("Add condition")
            }

            if rule.conditions.isEmpty {
                Text("No conditions — rule matches all files")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.leading)
            }

            ForEach(Array(rule.conditions.enumerated()), id: \.element.id) { index, condition in
                ConditionEditorView(
                    condition: Binding(
                        get: { rule.conditions[index] },
                        set: { rule.conditions[index] = $0 }
                    ),
                    onDelete: { removeCondition(at: index) }
                )
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(NSColor.underPageBackgroundColor))
        )
    }

    private var matchModeSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Match Mode", systemImage: "arrow.triangle.branch")
                .font(.headline)

            Picker("", selection: $rule.conditionMatchMode) {
                ForEach(ConditionMatchMode.allCases) { mode in
                    Text(mode.description).tag(mode)
                }
            }
            .pickerStyle(.radioGroup)
            .labelsHidden()
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(NSColor.underPageBackgroundColor))
        )
    }

    private var delaySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Delay", systemImage: "timer")
                .font(.headline)

            HStack {
                Slider(value: $rule.delaySeconds, in: 0...60, step: 0.5)
                    .frame(maxWidth: 200)

                Text("\(rule.delaySeconds, specifier: "%.1f")s")
                    .font(.body.monospacedDigit())

                Text("delay before processing")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(NSColor.underPageBackgroundColor))
        )
    }

    private var actionsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Actions", systemImage: "arrow.right.circle")
                    .font(.headline)

                Spacer()

                Button(action: addAction) {
                    Image(systemName: "plus.circle")
                }
                .buttonStyle(.borderless)
                .help("Add action")
            }

            if rule.actions.isEmpty {
                Text("No actions — file will not be processed")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.leading)
            }

            ForEach(Array(rule.actions.enumerated()), id: \.element.id) { index, action in
                ActionEditorView(
                    action: Binding(
                        get: { rule.actions[index] },
                        set: { rule.actions[index] = $0 }
                    ),
                    onDelete: { removeAction(at: index) },
                    onMoveUp: index > 0 ? { moveAction(from: index, to: index - 1) } : nil,
                    onMoveDown: index < rule.actions.count - 1 ? { moveAction(from: index, to: index + 1) } : nil
                )
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(NSColor.underPageBackgroundColor))
        )
    }

    private func addCondition() {
        rule.conditions.append(RuleCondition())
    }

    private func removeCondition(at index: Int) {
        rule.conditions.remove(at: index)
    }

    private func addAction() {
        rule.actions.append(RuleAction())
    }

    private func removeAction(at index: Int) {
        rule.actions.remove(at: index)
    }

    private func moveAction(from source: Int, to destination: Int) {
        rule.actions.swapAt(source, destination)
    }
}
