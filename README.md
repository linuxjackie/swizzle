# Swizzle

An open-source macOS file organization app — alternative to Hazel ($42).

Swizzle watches folders you choose and automatically organizes files based on rules you define. Move, copy, rename, tag, trash, or run scripts on files when they match your conditions.

## Features

- **Folder Monitoring** — Watch any folder for new or changed files using macOS FSEvents
- **Rule Engine** — Define rules with conditions (name, type, size, date, kind, tag) and actions (move, copy, rename, trash, tag, run script, open with)
- **Match Modes** — "All" conditions must match (AND) or "Any" condition matches (OR)
- **Subfolder Support** — Optionally include subfolders, with configurable depth
- **Activity Log** — Review every action Swizzle has taken
- **Menu Bar App** — Runs quietly in the menu bar with quick status access
- **Dark Mode** — Full Dark Mode support
- **Persistence** — All rules saved to `~/Library/Application Support/Swizzle/`

## Requirements

- macOS 13.0 Ventura or later
- Xcode 15.0 or later

## Building

### Xcode (Recommended)

1. Open `Package.swift` in Xcode:
   ```bash
   open Package.swift
   ```
2. Select the "Swizzle" scheme
3. Build & Run (⌘R)

### Command Line

```bash
swift build -c release
swift run
```

## Architecture

```
Sources/Swizzle/
├── SwizzleApp.swift          # @main entry point
├── Models/
│   ├── RuleCondition.swift   # Condition types and operators
│   ├── RuleAction.swift      # Action types and configurations
│   ├── Rule.swift            # Rule with conditions + actions
│   ├── FolderRuleSet.swift   # Folder + its rule collection
│   └── RuleLogEntry.swift    # Activity log entries
├── Services/
│   ├── FolderMonitorService.swift  # FSEvents-based folder watching
│   ├── RuleEvaluator.swift         # Matches files against rules
│   ├── FileActionService.swift     # Executes file operations
│   └── PersistenceService.swift    # JSON-based rule storage
├── ViewModels/
│   └── AppState.swift       # Observable app state
└── Views/
    ├── ContentView.swift     # Root split view
    ├── FolderListView.swift  # Folder sidebar
    ├── RuleListView.swift    # Rules for selected folder
    ├── RuleEditorView.swift  # Full rule editing
    ├── ConditionEditorView.swift  # Condition row editing
    ├── ActionEditorView.swift     # Action row editing
    ├── LogView.swift         # Activity log
    ├── MenuBarView.swift     # Menu bar extra popover
    └── SettingsView.swift    # Preferences window
```

## License

MIT
