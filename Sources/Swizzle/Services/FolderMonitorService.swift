import Foundation
import CoreServices

public protocol FolderMonitorDelegate: AnyObject {
    func folderMonitor(_ monitor: FolderMonitorService, didDetectChangesAt paths: [String], in folder: String)
    func folderMonitor(_ monitor: FolderMonitorService, didEncounterError error: Error, in folder: String)
}

public enum FolderMonitorError: LocalizedError {
    case streamCreationFailed(String)
    case folderDoesNotExist(String)

    public var errorDescription: String? {
        switch self {
        case .streamCreationFailed(let path):
            return "Failed to create file event stream for \(path)"
        case .folderDoesNotExist(let path):
            return "Folder does not exist: \(path)"
        }
    }
}

public class FolderMonitorService {
    private var streams: [String: FSEventStreamRef] = [:]
    private var streamRunLoops: [String: CFRunLoop] = [:]
    public weak var delegate: FolderMonitorDelegate?
    private let eventQueue = DispatchQueue(label: "com.swizzle.fsevents", qos: .utility)

    public init() {}

    public func startMonitoring(folder: String, includeSubfolders: Bool = false, latency: CFTimeInterval = 1.0) throws {
        let fileManager = FileManager.default
        var isDirectory: ObjCBool = false
        guard fileManager.fileExists(atPath: folder, isDirectory: &isDirectory), isDirectory.boolValue else {
            throw FolderMonitorError.folderDoesNotExist(folder)
        }

        if streams[folder] != nil {
            return
        }

        let pathsToWatch: CFArray = [folder as NSString] as CFArray
        let latencySeconds: CFTimeInterval = latency
        var context = FSEventStreamContext(
            version: 0,
            info: Unmanaged.passUnretained(self).toOpaque(),
            retain: nil,
            release: nil,
            copyDescription: nil
        )

        let flags = FSEventStreamCreateFlags(
            kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagIgnoreSelf
        )

        guard let stream = FSEventStreamCreate(
            kCFAllocatorDefault,
            eventCallback,
            &context,
            pathsToWatch,
            FSEventStreamEventId(kFSEventStreamEventIdSinceNow),
            latencySeconds,
            flags
        ) else {
            throw FolderMonitorError.streamCreationFailed(folder)
        }

        let runLoop = CFRunLoopGetCurrent()
        FSEventStreamScheduleWithRunLoop(stream, runLoop, CFRunLoopMode.defaultMode.rawValue)
        FSEventStreamStart(stream)

        streams[folder] = stream
        streamRunLoops[folder] = runLoop
    }

    public func stopMonitoring(folder: String) {
        guard let stream = streams[folder] else { return }
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
        streams.removeValue(forKey: folder)
        streamRunLoops.removeValue(forKey: folder)
    }

    public func stopAllMonitoring() {
        for folder in streams.keys {
            stopMonitoring(folder: folder)
        }
    }

    public var monitoredFolders: [String] {
        Array(streams.keys)
    }

    public func isMonitoring(folder: String) -> Bool {
        streams[folder] != nil
    }

    deinit {
        stopAllMonitoring()
    }
}

private let eventCallback: FSEventStreamCallback = { (streamRef, info, numEvents, eventPaths, eventFlags, eventIds) in
    guard let info = info else { return }
    let monitor = Unmanaged<FolderMonitorService>.fromOpaque(info).takeUnretainedValue()

    guard let paths = eventPaths as? [String] else { return }

    let flagsArray = UnsafeBufferPointer(start: eventFlags, count: numEvents)
    let idsArray = UnsafeBufferPointer(start: eventIds, count: numEvents)

    var filesToProcess: [String] = []
    var foldersWithChanges: Set<String> = []

    for i in 0..<numEvents {
        let path = paths[i]
        let flag = flagsArray[i]

        let isFile = (flag & FSEventStreamEventFlags(kFSEventStreamEventFlagItemIsFile)) != 0
        let isDir = (flag & FSEventStreamEventFlags(kFSEventStreamEventFlagItemIsDir)) != 0
        let isCreated = (flag & FSEventStreamEventFlags(kFSEventStreamEventFlagItemCreated)) != 0
        let isRenamed = (flag & FSEventStreamEventFlags(kFSEventStreamEventFlagItemRenamed)) != 0
        let isModified = (flag & FSEventStreamEventFlags(kFSEventStreamEventFlagItemModified)) != 0

        if isFile || (!isFile && !isDir) {
            if isCreated || isRenamed || isModified {
                filesToProcess.append(path)
            }
        }

        if isCreated || isRenamed {
            let parentFolder = (path as NSString).deletingLastPathComponent
            foldersWithChanges.insert(parentFolder)
        }
    }

    if !filesToProcess.isEmpty {
        for folder in monitor.streams.keys {
            let relevantFiles = filesToProcess.filter { $0.hasPrefix(folder) }
            if !relevantFiles.isEmpty {
                monitor.delegate?.folderMonitor(monitor, didDetectChangesAt: relevantFiles, in: folder)
            }
        }
    }
}
