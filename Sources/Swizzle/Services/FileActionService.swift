import Foundation
import AppKit

public enum FileActionError: LocalizedError {
    case sourceNotFound(String)
    case destinationAlreadyExists(String)
    case moveFailed(String, String)
    case copyFailed(String, String)
    case trashFailed(String)
    case scriptFailed(String, Int32)
    case attributeSetFailed(String)
    case invalidPattern(String)

    public var errorDescription: String? {
        switch self {
        case .sourceNotFound(let path): return "File not found: \(path)"
        case .destinationAlreadyExists(let path): return "Destination already exists: \(path)"
        case .moveFailed(let from, let to): return "Failed to move \(from) to \(to)"
        case .copyFailed(let from, let to): return "Failed to copy \(from) to \(to)"
        case .trashFailed(let path): return "Failed to move \(path) to trash"
        case .scriptFailed(let path, let code): return "Script \(path) exited with code \(code)"
        case .attributeSetFailed(let path): return "Failed to set attributes on \(path)"
        case .invalidPattern(let pattern): return "Invalid rename pattern: \(pattern)"
        }
    }
}

public class FileActionService {
    private let fileManager = FileManager.default
    private let workspace = NSWorkspace.shared

    public init() {}

    public func execute(_ action: RuleAction, on fileURL: URL) -> Result<String, FileActionError> {
        switch action.type {
        case .moveTo:
            return performMove(fileURL, destination: action.value)
        case .copyTo:
            return performCopy(fileURL, destination: action.value)
        case .trash:
            return performTrash(fileURL)
        case .rename:
            return performRename(fileURL, pattern: action.value)
        case .tag:
            return performTag(fileURL, tag: action.value)
        case .runScript:
            return performRunScript(fileURL, scriptPath: action.value)
        case .openWith:
            return performOpenWith(fileURL, appPath: action.value)
        }
    }

    private func performMove(_ fileURL: URL, destination: String) -> Result<String, FileActionError> {
        guard fileManager.fileExists(atPath: fileURL.path) else {
            return .failure(.sourceNotFound(fileURL.path))
        }

        let destURL = URL(fileURLWithPath: destination).appendingPathComponent(fileURL.lastPathComponent)

        guard !fileManager.fileExists(atPath: destURL.path) else {
            let uniqueName = uniqueFileURL(for: destURL)
            return moveFile(from: fileURL, to: uniqueName)
        }

        return moveFile(from: fileURL, to: destURL)
    }

    private func moveFile(from: URL, to: URL) -> Result<String, FileActionError> {
        do {
            try ensureDirectoryExists(at: to.deletingLastPathComponent())
            try fileManager.moveItem(at: from, to: to)
            return .success("Moved to \(to.path)")
        } catch {
            return .failure(.moveFailed(from.path, to.path))
        }
    }

    private func performCopy(_ fileURL: URL, destination: String) -> Result<String, FileActionError> {
        guard fileManager.fileExists(atPath: fileURL.path) else {
            return .failure(.sourceNotFound(fileURL.path))
        }

        let destURL = URL(fileURLWithPath: destination).appendingPathComponent(fileURL.lastPathComponent)
        let targetURL = fileManager.fileExists(atPath: destURL.path) ? uniqueFileURL(for: destURL) : destURL

        do {
            try ensureDirectoryExists(at: targetURL.deletingLastPathComponent())
            try fileManager.copyItem(at: fileURL, to: targetURL)
            return .success("Copied to \(targetURL.path)")
        } catch {
            return .failure(.copyFailed(fileURL.path, targetURL.path))
        }
    }

    private func performTrash(_ fileURL: URL) -> Result<String, FileActionError> {
        do {
            var resultingURL: NSURL?
            try fileManager.trashItem(at: fileURL, resultingItemURL: &resultingURL)
            let dest = resultingURL?.path ?? "Trash"
            return .success("Moved to Trash (\(dest))")
        } catch {
            return .failure(.trashFailed(fileURL.path))
        }
    }

    private func performRename(_ fileURL: URL, pattern: String) -> Result<String, FileActionError> {
        let originalName = fileURL.deletingPathExtension().lastPathComponent
        let ext = fileURL.pathExtension
        let dir = fileURL.deletingLastPathComponent()

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd-HHmmss"

        var newName = pattern
            .replacingOccurrences(of: "{name}", with: originalName)
            .replacingOccurrences(of: "{ext}", with: ext)
            .replacingOccurrences(of: "{date}", with: dateFormatter.string(from: Date()))
            .replacingOccurrences(of: "{counter}", with: "1")

        if !newName.hasSuffix(".\(ext)") && !ext.isEmpty {
            newName += ".\(ext)"
        }

        let newURL = dir.appendingPathComponent(newName)
        let finalURL = fileManager.fileExists(atPath: newURL.path) ? uniqueFileURL(for: newURL) : newURL

        do {
            try fileManager.moveItem(at: fileURL, to: finalURL)
            return .success("Renamed to \(finalURL.lastPathComponent)")
        } catch {
            return .failure(.moveFailed(fileURL.path, finalURL.path))
        }
    }

    private func performTag(_ fileURL: URL, tag: String) -> Result<String, FileActionError> {
        guard fileManager.fileExists(atPath: fileURL.path) else {
            return .failure(.sourceNotFound(fileURL.path))
        }

        do {
            var resourceValues = URLResourceValues()
            let existingTags = (try? fileURL.resourceValues(forKeys: [.tagNamesKey]).tagNames) ?? []
            let tagSet = Set(existingTags.map { $0.lowercased() })
            if !tagSet.contains(tag.lowercased()) {
                resourceValues.tagNames = (existingTags + [tag])
                try fileURL.setResourceValues(resourceValues)
            }
            return .success("Tagged with '\(tag)'")
        } catch {
            return .failure(.attributeSetFailed(fileURL.path))
        }
    }

    private func performRunScript(_ fileURL: URL, scriptPath: String) -> Result<String, FileActionError> {
        guard fileManager.isExecutableFile(atPath: scriptPath) else {
            return .failure(.sourceNotFound("Script not found or not executable: \(scriptPath)"))
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: scriptPath)
        process.arguments = [fileURL.path]

        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        do {
            try process.run()
            process.waitUntilExit()

            if process.terminationStatus == 0 {
                let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: outputData, encoding: .utf8) ?? ""
                return .success("Script ran successfully: \(output.trimmingCharacters(in: .whitespacesAndNewlines))")
            } else {
                let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
                let errorMsg = String(data: errorData, encoding: .utf8) ?? "Unknown error"
                return .failure(.scriptFailed(scriptPath, process.terminationStatus))
            }
        } catch {
            return .failure(.scriptFailed(scriptPath, -1))
        }
    }

    private func performOpenWith(_ fileURL: URL, appPath: String) -> Result<String, FileActionError> {
        let appURL = URL(fileURLWithPath: appPath)
        guard fileManager.fileExists(atPath: appURL.path) else {
            return .failure(.sourceNotFound("Application not found: \(appPath)"))
        }

        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        let opened = workspace.open([fileURL], withApplicationAt: appURL, configuration: configuration)
        if opened {
            return .success("Opened with \(appURL.lastPathComponent)")
        } else {
            return .failure(.scriptFailed("Open with \(appPath)", -1))
        }
    }

    private func ensureDirectoryExists(at url: URL) throws {
        var isDirectory: ObjCBool = false
        let path = url.path
        if !fileManager.fileExists(atPath: path, isDirectory: &isDirectory) {
            try fileManager.createDirectory(at: url, withIntermediateDirectories: true, attributes: nil)
        }
    }

    private func uniqueFileURL(for url: URL) -> URL {
        let dir = url.deletingLastPathComponent()
        let name = url.deletingPathExtension().lastPathComponent
        let ext = url.pathExtension
        var counter = 1

        var newURL: URL
        repeat {
            newURL = dir.appendingPathComponent("\(name)-\(counter)")
            if !ext.isEmpty {
                newURL = newURL.appendingPathExtension(ext)
            }
            counter += 1
        } while fileManager.fileExists(atPath: newURL.path)

        return newURL
    }
}
