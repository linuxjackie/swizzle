import Foundation

public enum PersistenceError: LocalizedError {
    case saveFailed(String)
    case loadFailed(String)
    case directoryCreationFailed(String)

    public var errorDescription: String? {
        switch self {
        case .saveFailed(let detail): return "Failed to save data: \(detail)"
        case .loadFailed(let detail): return "Failed to load data: \(detail)"
        case .directoryCreationFailed(let path): return "Failed to create directory: \(path)"
        }
    }
}

public class PersistenceService {
    private let fileManager = FileManager.default
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    private var appSupportDir: URL {
        let paths = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)
        return paths[0].appendingPathComponent("Swizzle", isDirectory: true)
    }

    private var folderRuleSetsURL: URL {
        appSupportDir.appendingPathComponent("folderRuleSets.json")
    }

    private var logURL: URL {
        appSupportDir.appendingPathComponent("activityLog.json")
    }

    public init() {
        self.encoder = JSONEncoder()
        self.encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.decoder = JSONDecoder()
    }

    private func ensureAppSupportDir() throws {
        var isDirectory: ObjCBool = false
        let path = appSupportDir.path
        if !fileManager.fileExists(atPath: path, isDirectory: &isDirectory) {
            try fileManager.createDirectory(at: appSupportDir, withIntermediateDirectories: true, attributes: nil)
        }
    }

    // MARK: - Folder Rule Sets

    public func saveFolderRuleSets(_ folderRuleSets: [FolderRuleSet]) throws {
        try ensureAppSupportDir()
        do {
            let data = try encoder.encode(folderRuleSets)
            try data.write(to: folderRuleSetsURL, options: .atomic)
        } catch {
            throw PersistenceError.saveFailed(error.localizedDescription)
        }
    }

    public func loadFolderRuleSets() throws -> [FolderRuleSet] {
        let path = folderRuleSetsURL.path
        guard fileManager.fileExists(atPath: path) else {
            return []
        }
        do {
            let data = try Data(contentsOf: folderRuleSetsURL)
            return try decoder.decode([FolderRuleSet].self, from: data)
        } catch {
            throw PersistenceError.loadFailed(error.localizedDescription)
        }
    }

    // MARK: - Individual Folder Rule Set

    public func saveFolderRuleSet(_ folderRuleSet: FolderRuleSet) throws {
        var all = try loadFolderRuleSets()
        if let index = all.firstIndex(where: { $0.id == folderRuleSet.id }) {
            all[index] = folderRuleSet
        } else {
            all.append(folderRuleSet)
        }
        try saveFolderRuleSets(all)
    }

    public func deleteFolderRuleSet(id: UUID) throws {
        var all = try loadFolderRuleSets()
        all.removeAll { $0.id == id }
        try saveFolderRuleSets(all)
    }

    // MARK: - Activity Log

    public func saveLogEntries(_ entries: [RuleLogEntry]) throws {
        try ensureAppSupportDir()
        do {
            let data = try encoder.encode(entries)
            try data.write(to: logURL, options: .atomic)
        } catch {
            throw PersistenceError.saveFailed(error.localizedDescription)
        }
    }

    public func appendLogEntry(_ entry: RuleLogEntry) throws {
        var entries = try loadLogEntries()
        entries.append(entry)
        if entries.count > 1000 {
            entries = Array(entries.suffix(1000))
        }
        try saveLogEntries(entries)
    }

    public func loadLogEntries() throws -> [RuleLogEntry] {
        let path = logURL.path
        guard fileManager.fileExists(atPath: path) else {
            return []
        }
        do {
            let data = try Data(contentsOf: logURL)
            return try decoder.decode([RuleLogEntry].self, from: data)
        } catch {
            throw PersistenceError.loadFailed(error.localizedDescription)
        }
    }

    public func clearLog() throws {
        try saveLogEntries([])
    }

    // MARK: - Export/Import

    public func exportRuleSets() throws -> Data {
        let all = try loadFolderRuleSets()
        return try encoder.encode(all)
    }

    public func importRuleSets(from data: Data) throws -> Int {
        let imported = try decoder.decode([FolderRuleSet].self, from: data)
        var existing = try loadFolderRuleSets()

        for ruleSet in imported {
            if let index = existing.firstIndex(where: { $0.id == ruleSet.id }) {
                existing[index] = ruleSet
            } else {
                existing.append(ruleSet)
            }
        }

        try saveFolderRuleSets(existing)
        return imported.count
    }
}
