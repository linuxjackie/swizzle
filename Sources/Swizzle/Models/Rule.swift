import Foundation

public enum ConditionMatchMode: String, Codable, CaseIterable, Identifiable, CustomStringConvertible {
    case all, any

    public var id: String { rawValue }

    public var description: String {
        switch self {
        case .all: return "All conditions must match (AND)"
        case .any: return "Any condition matches (OR)"
        }
    }
}

public struct Rule: Identifiable, Codable, Equatable {
    public var id: UUID
    public var name: String
    public var isEnabled: Bool
    public var conditions: [RuleCondition]
    public var conditionMatchMode: ConditionMatchMode
    public var actions: [RuleAction]
    public var sortOrder: Int
    public var delaySeconds: Double

    public init(
        id: UUID = UUID(),
        name: String = "New Rule",
        isEnabled: Bool = true,
        conditions: [RuleCondition] = [],
        conditionMatchMode: ConditionMatchMode = .all,
        actions: [RuleAction] = [],
        sortOrder: Int = 0,
        delaySeconds: Double = 0
    ) {
        self.id = id
        self.name = name
        self.isEnabled = isEnabled
        self.conditions = conditions
        self.conditionMatchMode = conditionMatchMode
        self.actions = actions
        self.sortOrder = sortOrder
        self.delaySeconds = delaySeconds
    }

    public var summary: String {
        let conditionSummary: String
        if conditions.isEmpty {
            conditionSummary = "No conditions"
        } else {
            let mode = conditionMatchMode == .all ? "all" : "any"
            conditionSummary = "\(conditions.count) condition(s) (\(mode))"
        }

        let actionSummary: String
        if actions.isEmpty {
            actionSummary = "no actions"
        } else {
            actionSummary = "\(actions.count) action(s)"
        }

        return "\(name): \(conditionSummary), \(actionSummary)"
    }
}
