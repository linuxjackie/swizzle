import XCTest
@testable import Swizzle

final class SwizzleTests: XCTestCase {

    // MARK: - Model Tests

    func testRuleConditionEncoding() throws {
        let condition = RuleCondition(
            type: .name,
            operator: .contains,
            value: "test"
        )
        let data = try JSONEncoder().encode(condition)
        let decoded = try JSONDecoder().decode(RuleCondition.self, from: data)
        XCTAssertEqual(condition.id, decoded.id)
        XCTAssertEqual(condition.type, decoded.type)
        XCTAssertEqual(condition.operator, decoded.operator)
        XCTAssertEqual(condition.value, decoded.value)
    }

    func testRuleConditionWithSecondValue() throws {
        let condition = RuleCondition(
            type: .size,
            operator: .isBetween,
            value: "1000",
            secondValue: "5000"
        )
        let data = try JSONEncoder().encode(condition)
        let decoded = try JSONDecoder().decode(RuleCondition.self, from: data)
        XCTAssertEqual(decoded.secondValue, "5000")
        XCTAssertTrue(decoded.operator.requiresSecondValue)
    }

    func testRuleActionEncoding() throws {
        let action = RuleAction(
            type: .moveTo,
            value: "/Users/test/Destination",
            shouldStopProcessing: true
        )
        let data = try JSONEncoder().encode(action)
        let decoded = try JSONDecoder().decode(RuleAction.self, from: data)
        XCTAssertEqual(action.type, decoded.type)
        XCTAssertEqual(action.value, decoded.value)
        XCTAssertTrue(decoded.shouldStopProcessing)
    }

    func testRuleEncoding() throws {
        let rule = Rule(
            name: "Test Rule",
            conditions: [
                RuleCondition(type: .name, operator: .contains, value: "photo"),
                RuleCondition(type: .fileExtension, operator: .equals, value: "jpg")
            ],
            conditionMatchMode: .all,
            actions: [
                RuleAction(type: .moveTo, value: "/Users/test/Pictures")
            ],
            sortOrder: 1
        )
        let data = try JSONEncoder().encode(rule)
        let decoded = try JSONDecoder().decode(Rule.self, from: data)
        XCTAssertEqual(rule.name, decoded.name)
        XCTAssertEqual(rule.conditions.count, 2)
        XCTAssertEqual(rule.actions.count, 1)
        XCTAssertEqual(rule.conditionMatchMode, .all)
    }

    func testRuleSummary() {
        let rule = Rule(
            name: "Photos",
            conditions: [
                RuleCondition(type: .name, operator: .contains, value: "photo")
            ],
            conditionMatchMode: .all,
            actions: [
                RuleAction(type: .moveTo, value: "/Pictures")
            ]
        )
        let summary = rule.summary
        XCTAssertTrue(summary.contains("Photos"))
        XCTAssertTrue(summary.contains("1 condition(s)"))
        XCTAssertTrue(summary.contains("1 action(s)"))
    }

    func testRuleEmptyConditions() {
        let rule = Rule(name: "Catch All")
        let result = rule.summary
        XCTAssertTrue(result.contains("No conditions"))
    }

    func testFolderRuleSetDisplayName() {
        let folder = FolderRuleSet(folderPath: "/Users/test/Documents/Work")
        XCTAssertEqual(folder.displayName, "Work")
    }

    func testFolderRuleSetParentPath() {
        let folder = FolderRuleSet(folderPath: "/Users/test/Documents/Work")
        XCTAssertEqual(folder.parentPath, "/Users/test/Documents")
    }

    // MARK: - RuleEvaluator Tests

    func testRuleEvaluatorEmptyConditions() {
        let evaluator = RuleEvaluator()
        let rule = Rule(name: "Match All", conditions: [], conditionMatchMode: .all)
        let url = URL(fileURLWithPath: "/tmp/test.txt")

        let result = evaluator.evaluate(fileAt: url, against: rule)
        switch result {
        case .success(let matches):
            XCTAssertTrue(matches, "Empty conditions should match all files")
        case .failure:
            XCTFail("Unexpected failure")
        }
    }

    func testRuleEvaluatorDisabledRule() {
        let evaluator = RuleEvaluator()
        let rule = Rule(name: "Disabled", isEnabled: false,
                        conditions: [RuleCondition(type: .name, operator: .contains, value: "anything")])
        let url = URL(fileURLWithPath: "/tmp/test.txt")

        let result = evaluator.evaluate(fileAt: url, against: rule)
        switch result {
        case .success(let matches):
            XCTAssertFalse(matches, "Disabled rule should not match")
        case .failure:
            XCTFail("Unexpected failure")
        }
    }

    func testRuleEvaluatorNameContains() {
        let evaluator = RuleEvaluator()
        let rule = Rule(
            name: "Photo Rule",
            conditions: [RuleCondition(type: .name, operator: .contains, value: "photo")],
            conditionMatchMode: .all
        )

        let matchingURL = URL(fileURLWithPath: "/tmp/my-photo.jpg")
        let nonMatchingURL = URL(fileURLWithPath: "/tmp/document.pdf")

        let matchResult = evaluator.evaluate(fileAt: matchingURL, against: rule)
        let nonMatchResult = evaluator.evaluate(fileAt: nonMatchingURL, against: rule)

        switch (matchResult, nonMatchResult) {
        case (.success(let matches), .success(let nonMatches)):
            XCTAssertTrue(matches)
            XCTAssertFalse(nonMatches)
        default:
            XCTFail("Unexpected failure")
        }
    }

    func testRuleEvaluatorNameEquals() {
        let evaluator = RuleEvaluator()
        let rule = Rule(
            name: "Exact Name",
            conditions: [RuleCondition(type: .name, operator: .equals, value: "README.md")],
            conditionMatchMode: .all
        )

        let matchingURL = URL(fileURLWithPath: "/tmp/README.md")
        let nonMatchingURL = URL(fileURLWithPath: "/tmp/readme.md")

        let matchResult = evaluator.evaluate(fileAt: matchingURL, against: rule)
        let nonMatchResult = evaluator.evaluate(fileAt: nonMatchingURL, against: rule)

        switch (matchResult, nonMatchResult) {
        case (.success(let matches), .success(let nonMatches)):
            XCTAssertTrue(matches)
            XCTAssertFalse(nonMatches)
        default:
            XCTFail("Unexpected failure")
        }
    }

    func testRuleEvaluatorExtensionEquals() {
        let evaluator = RuleEvaluator()
        let rule = Rule(
            name: "PDF Files",
            conditions: [RuleCondition(type: .fileExtension, operator: .equals, value: "pdf")],
            conditionMatchMode: .all
        )

        let pdfURL = URL(fileURLWithPath: "/tmp/document.pdf")
        let jpgURL = URL(fileURLWithPath: "/tmp/photo.jpg")

        let pdfResult = evaluator.evaluate(fileAt: pdfURL, against: rule)
        let jpgResult = evaluator.evaluate(fileAt: jpgURL, against: rule)

        switch (pdfResult, jpgResult) {
        case (.success(let pdfMatch), .success(let jpgMatch)):
            XCTAssertTrue(pdfMatch)
            XCTAssertFalse(jpgMatch)
        default:
            XCTFail("Unexpected failure")
        }
    }

    func testRuleEvaluatorNameBeginsWith() {
        let evaluator = RuleEvaluator()
        let rule = Rule(
            name: "IMG Prefix",
            conditions: [RuleCondition(type: .name, operator: .beginsWith, value: "IMG_")],
            conditionMatchMode: .all
        )

        let imgURL = URL(fileURLWithPath: "/tmp/IMG_001.jpg")
        let otherURL = URL(fileURLWithPath: "/tmp/photo.jpg")

        let imgResult = evaluator.evaluate(fileAt: imgURL, against: rule)
        let otherResult = evaluator.evaluate(fileAt: otherURL, against: rule)

        switch (imgResult, otherResult) {
        case (.success(let imgMatch), .success(let otherMatch)):
            XCTAssertTrue(imgMatch)
            XCTAssertFalse(otherMatch)
        default:
            XCTFail("Unexpected failure")
        }
    }

    func testRuleEvaluatorNameEndsWith() {
        let evaluator = RuleEvaluator()
        let rule = Rule(
            name: "Temporary Files",
            conditions: [RuleCondition(type: .name, operator: .endsWith, value: ".tmp")],
            conditionMatchMode: .all
        )

        let tmpURL = URL(fileURLWithPath: "/tmp/file.tmp")
        let txtURL = URL(fileURLWithPath: "/tmp/file.txt")

        let tmpResult = evaluator.evaluate(fileAt: tmpURL, against: rule)
        let txtResult = evaluator.evaluate(fileAt: txtURL, against: rule)

        switch (tmpResult, txtResult) {
        case (.success(let tmpMatch), .success(let txtMatch)):
            XCTAssertTrue(tmpMatch)
            XCTAssertFalse(txtMatch)
        default:
            XCTFail("Unexpected failure")
        }
    }

    func testRuleEvaluatorRegex() {
        let evaluator = RuleEvaluator()
        let rule = Rule(
            name: "Screenshot Pattern",
            conditions: [RuleCondition(type: .name, operator: .matchesRegex, value: "Screenshot \\d{4}-\\d{2}-\\d{2}")],
            conditionMatchMode: .all
        )

        let matchingURL = URL(fileURLWithPath: "/tmp/Screenshot 2024-01-15 at 15.30.00.png")
        let nonMatchingURL = URL(fileURLWithPath: "/tmp/IMG_001.jpg")

        let matchResult = evaluator.evaluate(fileAt: matchingURL, against: rule)
        let nonMatchResult = evaluator.evaluate(fileAt: nonMatchingURL, against: rule)

        switch (matchResult, nonMatchResult) {
        case (.success(let matches), .success(let nonMatches)):
            XCTAssertTrue(matches)
            XCTAssertFalse(nonMatches)
        default:
            XCTFail("Unexpected failure")
        }
    }

    func testRuleEvaluatorMatchModeAll() {
        let evaluator = RuleEvaluator()
        let rule = Rule(
            name: "JPG Photo",
            conditions: [
                RuleCondition(type: .name, operator: .contains, value: "photo"),
                RuleCondition(type: .fileExtension, operator: .equals, value: "jpg")
            ],
            conditionMatchMode: .all
        )

        let matchURL = URL(fileURLWithPath: "/tmp/photo.jpg")
        let noMatchURL1 = URL(fileURLWithPath: "/tmp/photo.png")
        let noMatchURL2 = URL(fileURLWithPath: "/tmp/document.jpg")

        XCTAssertTrue(evaluator.evaluate(fileAt: matchURL, against: rule) == .success(true))
        XCTAssertTrue(evaluator.evaluate(fileAt: noMatchURL1, against: rule) == .success(false))
        XCTAssertTrue(evaluator.evaluate(fileAt: noMatchURL2, against: rule) == .success(false))
    }

    func testRuleEvaluatorMatchModeAny() {
        let evaluator = RuleEvaluator()
        let rule = Rule(
            name: "Image or PDF",
            conditions: [
                RuleCondition(type: .fileExtension, operator: .equals, value: "jpg"),
                RuleCondition(type: .fileExtension, operator: .equals, value: "pdf")
            ],
            conditionMatchMode: .any
        )

        let jpgURL = URL(fileURLWithPath: "/tmp/photo.jpg")
        let pdfURL = URL(fileURLWithPath: "/tmp/document.pdf")
        let txtURL = URL(fileURLWithPath: "/tmp/notes.txt")

        XCTAssertTrue(evaluator.evaluate(fileAt: jpgURL, against: rule) == .success(true))
        XCTAssertTrue(evaluator.evaluate(fileAt: pdfURL, against: rule) == .success(true))
        XCTAssertTrue(evaluator.evaluate(fileAt: txtURL, against: rule) == .success(false))
    }

    func testRuleEvaluatorKindCondition() {
        let evaluator = RuleEvaluator()
        let imageRule = Rule(
            name: "Images",
            conditions: [RuleCondition(type: .kind, operator: .equals, value: "public.image")],
            conditionMatchMode: .all
        )

        let jpgURL = URL(fileURLWithPath: "/tmp/photo.jpg")
        let result = evaluator.evaluate(fileAt: jpgURL, against: imageRule)
        switch result {
        case .success:
            XCTAssertNoThrow(try result.get())
        case .failure:
            XCTFail("Kind evaluation should not throw")
        }
    }

    // MARK: - FolderRuleSet Tests

    func testFolderRuleSetDefaults() {
        let folder = FolderRuleSet()
        XCTAssertTrue(folder.isWatching)
        XCTAssertFalse(folder.includeSubfolders)
        XCTAssertEqual(folder.rules.count, 0)
        XCTAssertEqual(folder.maxDepth, 0)
    }

    func testFolderRuleSetEquality() {
        let id = UUID()
        let folder1 = FolderRuleSet(id: id, folderPath: "/test")
        let folder2 = FolderRuleSet(id: id, folderPath: "/test")
        XCTAssertEqual(folder1, folder2)
    }

    // MARK: - RuleLogEntry Tests

    func testRuleLogEntryFormattedTimestamp() {
        let entry = RuleLogEntry(
            folderPath: "/test",
            fileName: "test.txt",
            ruleName: "Test Rule",
            actionDescription: "Moved to /dest"
        )
        XCTAssertFalse(entry.formattedTimestamp.isEmpty)
        XCTAssertTrue(entry.success)
        XCTAssertNil(entry.errorMessage)
    }

    func testRuleLogEntryFailure() {
        let entry = RuleLogEntry(
            folderPath: "/test",
            fileName: "test.txt",
            ruleName: "Test Rule",
            actionDescription: "Move failed",
            success: false,
            errorMessage: "File not found"
        )
        XCTAssertFalse(entry.success)
        XCTAssertEqual(entry.errorMessage, "File not found")
    }

    // MARK: - Persistence Tests

    func testPersistenceRoundTrip() throws {
        let persistence = PersistenceService()

        let folder = FolderRuleSet(
            folderPath: "/tmp/swizzle-test",
            rules: [
                Rule(name: "Test Rule", conditions: [
                    RuleCondition(type: .name, operator: .contains, value: "test")
                ])
            ]
        )

        try persistence.saveFolderRuleSet(folder)
        let loaded = try persistence.loadFolderRuleSets()
        XCTAssertTrue(loaded.contains(where: { $0.id == folder.id }))

        try persistence.deleteFolderRuleSet(id: folder.id)
        let afterDelete = try persistence.loadFolderRuleSets()
        XCTAssertFalse(afterDelete.contains(where: { $0.id == folder.id }))
    }

    func testLogPersistence() throws {
        let persistence = PersistenceService()

        let entry = RuleLogEntry(
            folderPath: "/tmp",
            fileName: "test.txt",
            ruleName: "Rule",
            actionDescription: "Moved"
        )

        try persistence.appendLogEntry(entry)
        let loaded = try persistence.loadLogEntries()
        XCTAssertTrue(loaded.contains(where: { $0.id == entry.id }))

        try persistence.clearLog()
        let afterClear = try persistence.loadLogEntries()
        XCTAssertTrue(afterClear.isEmpty)
    }

    func testExportImport() throws {
        let persistence = PersistenceService()

        let folder = FolderRuleSet(folderPath: "/tmp/export-test")
        try persistence.saveFolderRuleSet(folder)

        let data = try persistence.exportRuleSets()
        XCTAssertFalse(data.isEmpty)

        try persistence.deleteFolderRuleSet(id: folder.id)
        let count = try persistence.importRuleSets(from: data)
        XCTAssertEqual(count, 1)
    }

    // MARK: - FileActionService Tests

    func testFileActionServiceTrashValidation() {
        let service = FileActionService()
        let nonExistentURL = URL(fileURLWithPath: "/tmp/nonexistent-file-12345.txt")
        let trashAction = RuleAction(type: .trash)

        let result = service.execute(trashAction, on: nonExistentURL)
        switch result {
        case .success:
            XCTFail("Should not succeed trashing non-existent file")
        case .failure(let error):
            XCTAssertTrue(error is FileActionError)
        }
    }

    func testFileActionServiceInvalidScript() {
        let service = FileActionService()
        let url = URL(fileURLWithPath: "/tmp/test.txt")
        let scriptAction = RuleAction(type: .runScript, value: "/nonexistent/script.sh")

        let result = service.execute(scriptAction, on: url)
        switch result {
        case .success:
            XCTFail("Should not succeed with non-existent script")
        case .failure:
            break
        }
    }

    // MARK: - Model Edge Cases

    func testConditionTypeSupportedOperators() {
        XCTAssertTrue(ConditionType.name.supportedOperators.contains(.contains))
        XCTAssertTrue(ConditionType.size.supportedOperators.contains(.isGreaterThan))
        XCTAssertTrue(ConditionType.size.supportedOperators.contains(.isBetween))
        XCTAssertTrue(ConditionType.dateCreated.supportedOperators.contains(.isBefore))
        XCTAssertTrue(ConditionType.tag.supportedOperators.contains(.isNot))
        XCTAssertFalse(ConditionType.name.supportedOperators.contains(.isGreaterThan))
    }

    func testActionTypeRequiresPath() {
        XCTAssertTrue(ActionType.moveTo.requiresPath)
        XCTAssertFalse(ActionType.trash.requiresPath)
        XCTAssertTrue(ActionType.rename.requiresPath)
    }

    func testActionTypePlaceholder() {
        XCTAssertFalse(ActionType.trash.placeholder.isEmpty == false)
        XCTAssertTrue(ActionType.moveTo.placeholder.contains("/path"))
    }
}
