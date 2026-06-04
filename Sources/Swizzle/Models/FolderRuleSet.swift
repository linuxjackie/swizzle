import Foundation

public struct FolderRuleSet: Identifiable, Codable, Equatable {
    public var id: UUID
    public var folderPath: String
    public var folderBookmark: Data?
    public var isWatching: Bool
    public var rules: [Rule]
    public var includeSubfolders: Bool
    public var maxDepth: Int

    public init(
        id: UUID = UUID(),
        folderPath: String = "",
        folderBookmark: Data? = nil,
        isWatching: Bool = true,
        rules: [Rule] = [],
        includeSubfolders: Bool = false,
        maxDepth: Int = 0
    ) {
        self.id = id
        self.folderPath = folderPath
        self.folderBookmark = folderBookmark
        self.isWatching = isWatching
        self.rules = rules
        self.includeSubfolders = includeSubfolders
        self.maxDepth = maxDepth
    }

    public var displayName: String {
        (folderPath as NSString).lastPathComponent
    }

    public var parentPath: String {
        (folderPath as NSString).deletingLastPathComponent
    }
}
