import Foundation

public struct RuleLogEntry: Identifiable, Codable, Equatable {
    public var id: UUID
    public var timestamp: Date
    public var folderPath: String
    public var fileName: String
    public var ruleName: String
    public var actionDescription: String
    public var success: Bool
    public var errorMessage: String?

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        folderPath: String,
        fileName: String,
        ruleName: String,
        actionDescription: String,
        success: Bool = true,
        errorMessage: String? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.folderPath = folderPath
        self.fileName = fileName
        self.ruleName = ruleName
        self.actionDescription = actionDescription
        self.success = success
        self.errorMessage = errorMessage
    }

    public var formattedTimestamp: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .medium
        return formatter.string(from: timestamp)
    }
}
