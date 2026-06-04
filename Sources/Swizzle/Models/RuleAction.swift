import Foundation

public enum ActionType: String, Codable, CaseIterable, Identifiable, CustomStringConvertible {
    case moveTo, copyTo, trash, rename, tag, runScript, openWith

    public var id: String { rawValue }

    public var description: String {
        switch self {
        case .moveTo: return "Move to Folder"
        case .copyTo: return "Copy to Folder"
        case .trash: return "Move to Trash"
        case .rename: return "Rename File"
        case .tag: return "Add Tag"
        case .runScript: return "Run Shell Script"
        case .openWith: return "Open With Application"
        }
    }

    public var requiresPath: Bool {
        switch self {
        case .moveTo, .copyTo, .runScript, .openWith: return true
        case .trash: return false
        case .rename, .tag: return true
        }
    }

    public var placeholder: String {
        switch self {
        case .moveTo: return "/path/to/destination"
        case .copyTo: return "/path/to/destination"
        case .trash: return ""
        case .rename: return "New name pattern (use {name}, {ext}, {date}, {counter})"
        case .tag: return "Tag name"
        case .runScript: return "/path/to/script.sh"
        case .openWith: return "/Applications/App.app"
        }
    }
}

public struct RuleAction: Identifiable, Codable, Equatable {
    public var id: UUID
    public var type: ActionType
    public var value: String
    public var shouldStopProcessing: Bool

    public init(
        id: UUID = UUID(),
        type: ActionType = .moveTo,
        value: String = "",
        shouldStopProcessing: Bool = false
    ) {
        self.id = id
        self.type = type
        self.value = value
        self.shouldStopProcessing = shouldStopProcessing
    }
}
