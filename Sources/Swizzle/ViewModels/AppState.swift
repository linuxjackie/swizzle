import Foundation
import SwiftUI
import Combine

@MainActor
public class AppState: ObservableObject {
    // MARK: - Published State

    @Published public var folderRuleSets: [FolderRuleSet] = []
    @Published public var selectedFolderId: UUID?
    @Published public var logEntries: [RuleLogEntry] = []
    @Published public var isMonitoringActive: Bool = false
    @Published public var selectedView: SidebarSelection = .folders
    @Published public var isEditingRule: Rule?
    @Published public var showSettings: Bool = false
    @Published public var showFileDropZone: Bool = false

    // MARK: - Services

    public let folderMonitor = FolderMonitorService()
    public let ruleEvaluator = RuleEvaluator()
    public let fileActionService = FileActionService()
    public let persistence = PersistenceService()

    private var processingQueue = DispatchQueue(label: "com.swizzle.processing", qos: .utility)
    private var isProcessing = false

    public init() {
        folderMonitor.delegate = self
        loadPersistedState()
    }

    // MARK: - Folder Management

    public var selectedFolderRuleSet: FolderRuleSet? {
        guard let id = selectedFolderId else { return nil }
        return folderRuleSets.first { $0.id == id }
    }

    public func addFolder(path: String) {
        guard !path.isEmpty else { return }
        guard !folderRuleSets.contains(where: { $0.folderPath == path }) else { return }

        let newSet = FolderRuleSet(folderPath: path, isWatching: true)
        folderRuleSets.append(newSet)
        selectedFolderId = newSet.id
        persistFolderRuleSets()

        if newSet.isWatching {
            startMonitoring(newSet)
        }
    }

    public func removeFolder(id: UUID) {
        guard let index = folderRuleSets.firstIndex(where: { $0.id == id }) else { return }
        let set = folderRuleSets[index]
        folderMonitor.stopMonitoring(folder: set.folderPath)
        folderRuleSets.remove(at: index)

        if selectedFolderId == id {
            selectedFolderId = folderRuleSets.first?.id
        }

        try? persistence.deleteFolderRuleSet(id: id)
    }

    public func toggleWatching(for folderId: UUID) {
        guard let index = folderRuleSets.firstIndex(where: { $0.id == folderId }) else { return }
        folderRuleSets[index].isWatching.toggle()
        let set = folderRuleSets[index]

        if set.isWatching {
            startMonitoring(set)
        } else {
            folderMonitor.stopMonitoring(folder: set.folderPath)
        }

        persistFolderRuleSets()
    }

    public func toggleSubfolders(for folderId: UUID) {
        guard let index = folderRuleSets.firstIndex(where: { $0.id == folderId }) else { return }
        folderRuleSets[index].includeSubfolders.toggle()
        let set = folderRuleSets[index]

        if set.isWatching {
            folderMonitor.stopMonitoring(folder: set.folderPath)
            startMonitoring(set)
        }

        persistFolderRuleSets()
    }

    // MARK: - Rule Management

    public func addRule(to folderId: UUID) {
        guard let index = folderRuleSets.firstIndex(where: { $0.id == folderId }) else { return }
        let newRule = Rule(name: "New Rule \(folderRuleSets[index].rules.count + 1)", sortOrder: folderRuleSets[index].rules.count)
        folderRuleSets[index].rules.append(newRule)
        isEditingRule = newRule
        persistFolderRuleSets()
    }

    public func updateRule(_ rule: Rule, in folderId: UUID) {
        guard let folderIndex = folderRuleSets.firstIndex(where: { $0.id == folderId }),
              let ruleIndex = folderRuleSets[folderIndex].rules.firstIndex(where: { $0.id == rule.id }) else {
            return
        }
        folderRuleSets[folderIndex].rules[ruleIndex] = rule
        persistFolderRuleSets()
    }

    public func removeRule(ruleId: UUID, from folderId: UUID) {
        guard let folderIndex = folderRuleSets.firstIndex(where: { $0.id == folderId }) else { return }
        folderRuleSets[folderIndex].rules.removeAll { $0.id == ruleId }

        for (i, _) in folderRuleSets[folderIndex].rules.enumerated() {
            folderRuleSets[folderIndex].rules[i].sortOrder = i
        }

        if isEditingRule?.id == ruleId {
            isEditingRule = nil
        }

        persistFolderRuleSets()
    }

    public func moveRule(from source: IndexSet, to destination: Int, in folderId: UUID) {
        guard let folderIndex = folderRuleSets.firstIndex(where: { $0.id == folderId }) else { return }
        folderRuleSets[folderIndex].rules.move(fromOffsets: source, toOffset: destination)

        for (i, _) in folderRuleSets[folderIndex].rules.enumerated() {
            folderRuleSets[folderIndex].rules[i].sortOrder = i
        }

        persistFolderRuleSets()
    }

    public func toggleRule(_ ruleId: UUID, in folderId: UUID) {
        guard let folderIndex = folderRuleSets.firstIndex(where: { $0.id == folderId }),
              let ruleIndex = folderRuleSets[folderIndex].rules.firstIndex(where: { $0.id == ruleId }) else {
            return
        }
        folderRuleSets[folderIndex].rules[ruleIndex].isEnabled.toggle()
        persistFolderRuleSets()
    }

    public func duplicateRule(_ ruleId: UUID, in folderId: UUID) {
        guard let folderIndex = folderRuleSets.firstIndex(where: { $0.id == folderId }),
              let rule = folderRuleSets[folderIndex].rules.first(where: { $0.id == ruleId }) else {
            return
        }
        var duplicate = rule
        duplicate.id = UUID()
        duplicate.name = "\(rule.name) Copy"
        duplicate.sortOrder = folderRuleSets[folderIndex].rules.count
        folderRuleSets[folderIndex].rules.append(duplicate)
        persistFolderRuleSets()
    }

    // MARK: - Processing

    public func processFile(at path: String, in folderId: UUID) {
        guard let folderRuleSet = folderRuleSets.first(where: { $0.id == folderId }) else { return }

        let sortedRules = folderRuleSet.rules
            .filter { $0.isEnabled }
            .sorted { $0.sortOrder < $1.sortOrder }

        let fileURL = URL(fileURLWithPath: path)

        for rule in sortedRules {
            let result = ruleEvaluator.evaluate(fileAt: fileURL, against: rule)
            switch result {
            case .success(true):
                for action in rule.actions {
                    let actionResult = fileActionService.execute(action, on: fileURL)
                    let success: Bool
                    let description: String
                    let errorMessage: String?

                    switch actionResult {
                    case .success(let desc):
                        success = true
                        description = desc
                        errorMessage = nil
                    case .failure(let error):
                        success = false
                        description = action.type.description
                        errorMessage = error.localizedDescription
                    }

                    let logEntry = RuleLogEntry(
                        folderPath: folderRuleSet.folderPath,
                        fileName: fileURL.lastPathComponent,
                        ruleName: rule.name,
                        actionDescription: description,
                        success: success,
                        errorMessage: errorMessage
                    )

                    Task { @MainActor in
                        self.logEntries.append(logEntry)
                        try? self.persistence.appendLogEntry(logEntry)
                    }

                    if action.shouldStopProcessing {
                        return
                    }
                }
                return
            case .success(false):
                continue
            case .failure:
                continue
            }
        }
    }

    // MARK: - Monitoring

    private func startMonitoring(_ set: FolderRuleSet) {
        do {
            try folderMonitor.startMonitoring(
                folder: set.folderPath,
                includeSubfolders: set.includeSubfolders,
                latency: 1.0
            )
            isMonitoringActive = true
        } catch {
            dump("Failed to start monitoring \(set.folderPath): \(error.localizedDescription)")
        }
    }

    // MARK: - Persistence

    private func loadPersistedState() {
        folderRuleSets = (try? persistence.loadFolderRuleSets()) ?? []
        logEntries = (try? persistence.loadLogEntries()) ?? []
        selectedFolderId = folderRuleSets.first?.id

        for set in folderRuleSets where set.isWatching {
            startMonitoring(set)
        }
    }

    private func persistFolderRuleSets() {
        try? persistence.saveFolderRuleSets(folderRuleSets)
    }

    public func clearLog() {
        logEntries.removeAll()
        try? persistence.clearLog()
    }

    // MARK: - App Lifecycle

    public func applicationWillTerminate() {
        folderMonitor.stopAllMonitoring()
        persistFolderRuleSets()
    }
}

// MARK: - FolderMonitorDelegate

extension AppState: FolderMonitorDelegate {
    nonisolated public func folderMonitor(_ monitor: FolderMonitorService, didDetectChangesAt paths: [String], in folder: String) {
        Task { @MainActor in
            guard let folderId = self.folderRuleSets.first(where: { $0.folderPath == folder })?.id else { return }

            for path in paths {
                var isDirectory: ObjCBool = false
                if FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory), !isDirectory.boolValue {
                    self.processFile(at: path, in: folderId)
                }
            }
        }
    }

    nonisolated public func folderMonitor(_ monitor: FolderMonitorService, didEncounterError error: Error, in folder: String) {
        Task { @MainActor in
            let entry = RuleLogEntry(
                folderPath: folder,
                fileName: "",
                ruleName: "System",
                actionDescription: "Monitoring error: \(error.localizedDescription)",
                success: false,
                errorMessage: error.localizedDescription
            )
            self.logEntries.append(entry)
            try? self.persistence.appendLogEntry(entry)
        }
    }
}

// MARK: - Navigation

public enum SidebarSelection: String, CaseIterable, Identifiable {
    case folders, log

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .folders: return "Folders"
        case .log: return "Activity Log"
        }
    }

    public var systemImage: String {
        switch self {
        case .folders: return "folder"
        case .log: return "list.bullet.rectangle"
        }
    }
}
