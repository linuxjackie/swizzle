import Foundation
import UniformTypeIdentifiers

public enum RuleEvaluationError: LocalizedError {
    case cannotReadFileAttributes(String)
    case invalidRegularExpression(String)

    public var errorDescription: String? {
        switch self {
        case .cannotReadFileAttributes(let path): return "Cannot read attributes for file: \(path)"
        case .invalidRegularExpression(let pattern): return "Invalid regex pattern: \(pattern)"
        }
    }
}

public class RuleEvaluator {
    private let fileManager = FileManager.default
    private var regexCache: [String: NSRegularExpression] = [:]

    public init() {}

    public func evaluate(fileAt url: URL, against rule: Rule) -> Result<Bool, RuleEvaluationError> {
        guard rule.isEnabled else { return .success(false) }
        guard !rule.conditions.isEmpty else { return .success(true) }

        let results = rule.conditions.map { condition in
            evaluateCondition(condition, against: url)
        }

        switch rule.conditionMatchMode {
        case .all:
            let allMatch = results.allSatisfy { $0 == true }
            return .success(allMatch)
        case .any:
            let anyMatch = results.contains { $0 == true }
            return .success(anyMatch)
        }
    }

    private func evaluateCondition(_ condition: RuleCondition, against url: URL) -> Bool {
        switch condition.type {
        case .name:
            return evaluateNameCondition(condition, url: url)
        case .fileExtension:
            return evaluateExtensionCondition(condition, url: url)
        case .size:
            return evaluateSizeCondition(condition, url: url)
        case .dateCreated, .dateModified, .dateLastOpened:
            return evaluateDateCondition(condition, url: url)
        case .kind:
            return evaluateKindCondition(condition, url: url)
        case .tag:
            return evaluateTagCondition(condition, url: url)
        case .contents:
            return evaluateContentsCondition(condition, url: url)
        }
    }

    private func evaluateNameCondition(_ condition: RuleCondition, url: URL) -> Bool {
        let name = url.lastPathComponent
        return evaluateString(name, with: condition)
    }

    private func evaluateExtensionCondition(_ condition: RuleCondition, url: URL) -> Bool {
        let ext = url.pathExtension.lowercased()
        return evaluateString(ext, with: condition)
    }

    private func evaluateSizeCondition(_ condition: RuleCondition, url: URL) -> Bool {
        guard let attrs = try? fileManager.attributesOfItem(atPath: url.path),
              let fileSize = attrs[.size] as? NSNumber else {
            return false
        }
        let size = fileSize.int64Value

        guard let conditionValue = Int64(condition.value) else { return false }

        switch condition.operator {
        case .equals:
            return size == conditionValue
        case .isGreaterThan:
            return size > conditionValue
        case .isLessThan:
            return size < conditionValue
        case .isBetween:
            guard let secondValue = condition.secondValue.flatMap(Int64.init) else {
                return false
            }
            let lower = min(conditionValue, secondValue)
            let upper = max(conditionValue, secondValue)
            return size >= lower && size <= upper
        default:
            return false
        }
    }

    private func evaluateDateCondition(_ condition: RuleCondition, url: URL) -> Bool {
        let dateKey: FileAttributeKey
        switch condition.type {
        case .dateCreated: dateKey = .creationDate
        case .dateModified: dateKey = .modificationDate
        case .dateLastOpened: dateKey = .modificationDate
        default: return false
        }

        guard let attrs = try? fileManager.attributesOfItem(atPath: url.path),
              let fileDate = attrs[dateKey] as? Date else {
            return false
        }

        switch condition.operator {
        case .isBefore:
            guard let refDate = parseDate(condition.value) else { return false }
            return fileDate < refDate
        case .isAfter:
            guard let refDate = parseDate(condition.value) else { return false }
            return fileDate > refDate
        case .isWithin:
            guard let seconds = TimeInterval(condition.value) else { return false }
            let interval = Date().timeIntervalSince(fileDate)
            return interval <= seconds
        default:
            return false
        }
    }

    private func evaluateKindCondition(_ condition: RuleCondition, url: URL) -> Bool {
        guard let resourceValues = try? url.resourceValues(forKeys: [.contentTypeKey]),
              let contentType = resourceValues.contentType else {
            return false
        }

        let kindString = condition.value.lowercased()
        let typeDescription: String

        switch kindString {
        case "image", "images":
            typeDescription = "public.image"
        case "video", "videos":
            typeDescription = "public.movie"
        case "audio", "music":
            typeDescription = "public.audio"
        case "document", "documents", "documentation":
            typeDescription = "public.composite-content"
        case "text", "textfile", "txt":
            typeDescription = "public.plain-text"
        case "pdf":
            typeDescription = "com.adobe.pdf"
        case "archive", "zip":
            typeDescription = "public.archive"
        case "code", "sourcecode", "source":
            typeDescription = "public.source-code"
        case "folder", "directory":
            typeDescription = "public.folder"
        case "application", "app":
            typeDescription = "com.apple.application"
        default:
            typeDescription = condition.value
        }

        let knownType = UTType(typeDescription)
        return evaluateString(contentType.identifier, with: condition)
    }

    private func evaluateTagCondition(_ condition: RuleCondition, url: URL) -> Bool {
        guard let resourceValues = try? url.resourceValues(forKeys: [.tagNamesKey]),
              let tags = resourceValues.tagNames else {
            return false
        }

        let tagValue = condition.value.lowercased()

        switch condition.operator {
        case .equals:
            return tags.contains { $0.lowercased() == tagValue }
        case .isNot:
            return !tags.contains { $0.lowercased() == tagValue }
        case .contains:
            return tags.contains { $0.lowercased().contains(tagValue) }
        default:
            return false
        }
    }

    private func evaluateContentsCondition(_ condition: RuleCondition, url: URL) -> Bool {
        guard let content = try? String(contentsOf: url, encoding: .utf8) else {
            return false
        }
        return evaluateString(content, with: condition)
    }

    private func evaluateString(_ string: String, with condition: RuleCondition) -> Bool {
        switch condition.operator {
        case .contains:
            return string.localizedCaseInsensitiveContains(condition.value)
        case .equals:
            return string.lowercased() == condition.value.lowercased()
        case .beginsWith:
            return string.lowercased().hasPrefix(condition.value.lowercased())
        case .endsWith:
            return string.lowercased().hasSuffix(condition.value.lowercased())
        case .matchesRegex:
            return evaluateRegex(string, pattern: condition.value)
        default:
            return false
        }
    }

    private func evaluateRegex(_ string: String, pattern: String) -> Bool {
        let regex: NSRegularExpression
        if let cached = regexCache[pattern] {
            regex = cached
        } else {
            guard let compiled = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
                return false
            }
            regexCache[pattern] = compiled
            regex = compiled
        }
        let range = NSRange(string.startIndex..<string.endIndex, in: string)
        return regex.firstMatch(in: string, options: [], range: range) != nil
    }

    private func parseDate(_ string: String) -> Date? {
        let formatters: [DateFormatter] = {
            let iso = ISO8601DateFormatter()
            iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

            let formats = [
                "yyyy-MM-dd",
                "yyyy-MM-dd'T'HH:mm:ssZ",
                "yyyy-MM-dd'T'HH:mm:ss.SSSZ",
                "MM/dd/yyyy",
                "MM/dd/yy"
            ]
            return formats.map { fmt in
                let f = DateFormatter()
                f.dateFormat = fmt
                f.locale = Locale(identifier: "en_US_POSIX")
                return f
            }
        }()

        if let date = iso.date(from: string) { return date }

        for formatter in formatters {
            if let date = formatter.date(from: string) { return date }
        }

        return nil
    }
}
