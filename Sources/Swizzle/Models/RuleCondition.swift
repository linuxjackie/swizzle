import Foundation

public enum ConditionType: String, Codable, CaseIterable, Identifiable, CustomStringConvertible {
    case name, fileExtension, size, dateCreated, dateModified, dateLastOpened, kind, tag, contents

    public var id: String { rawValue }

    public var description: String {
        switch self {
        case .name: return "Name"
        case .fileExtension: return "Extension"
        case .size: return "File Size"
        case .dateCreated: return "Date Created"
        case .dateModified: return "Date Modified"
        case .dateLastOpened: return "Date Last Opened"
        case .kind: return "Kind"
        case .tag: return "Tag"
        case .contents: return "Contents"
        }
    }

    public var supportedOperators: [ConditionOperator] {
        switch self {
        case .name, .fileExtension, .kind:
            return [.contains, .equals, .beginsWith, .endsWith, .matchesRegex]
        case .size:
            return [.equals, .isGreaterThan, .isLessThan, .isBetween]
        case .dateCreated, .dateModified, .dateLastOpened:
            return [.isBefore, .isAfter, .isWithin]
        case .tag:
            return [.equals, .isNot, .contains]
        case .contents:
            return [.contains, .matchesRegex]
        }
    }
}

public enum ConditionOperator: String, Codable, CaseIterable, Identifiable, CustomStringConvertible {
    case contains, equals, beginsWith, endsWith, matchesRegex
    case isGreaterThan, isLessThan, isBetween
    case isBefore, isAfter, isWithin
    case isNot

    public var id: String { rawValue }

    public var description: String {
        switch self {
        case .contains: return "contains"
        case .equals: return "equals"
        case .beginsWith: return "begins with"
        case .endsWith: return "ends with"
        case .matchesRegex: return "matches regex"
        case .isGreaterThan: return "is greater than"
        case .isLessThan: return "is less than"
        case .isBetween: return "is between"
        case .isBefore: return "is before"
        case .isAfter: return "is after"
        case .isWithin: return "is within"
        case .isNot: return "is not"
        }
    }

    public var requiresSecondValue: Bool {
        self == .isBetween
    }
}

public struct RuleCondition: Identifiable, Codable, Equatable {
    public var id: UUID
    public var type: ConditionType
    public var `operator`: ConditionOperator
    public var value: String
    public var secondValue: String?

    public init(
        id: UUID = UUID(),
        type: ConditionType = .name,
        operator: ConditionOperator = .contains,
        value: String = "",
        secondValue: String? = nil
    ) {
        self.id = id
        self.type = type
        self.operator = `operator`
        self.value = value
        self.secondValue = secondValue
    }
}
