import XCTest
@testable import AquaLab

final class AquariumValidatorTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Taipei")!
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int, _ second: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second))!
    }

    private var now: Date { date(2026, 12, 29, 14, 0) }

    /// 一份可以直接創建魚缸的草稿：中型缸、孔雀魚 6 尾、26°C、基本設備全開、12/29 19:00 創建魚缸。
    private func validDraft() -> AquariumDraft {
        AquariumDraft(
            tankName: "小藍的家",
            tankSize: .medium,
            species: .guppy,
            fishCount: 6,
            theme: .meadow,
            waterTemperature: 26.0,
            lightBrightness: 80,
            ledTint: .aqua,
            aerator: true,
            filter: true,
            livePlants: true,
            heater: false,
            setupDate: date(2026, 12, 29, 19, 0),
            maintenanceDates: [],
            note: ""
        )
    }

    private func validate(_ draft: AquariumDraft) -> AquariumIssue? {
        AquariumValidator.validate(draft, now: now, calendar: calendar)
    }

    // MARK: - 基本合格

    func testValidDraftPasses() {
        XCTAssertNil(validate(validDraft()))
    }

    // MARK: - 魚缸名稱

    func testMissingTankNameIsRejected() {
        var draft = validDraft()
        draft.tankName = ""
        XCTAssertEqual(validate(draft), .missingName)

        draft.tankName = "  \n\t "
        XCTAssertEqual(validate(draft), .missingName)
    }

    func testTankNameLengthBoundary() {
        var draft = validDraft()
        draft.tankName = String(repeating: "魚", count: EcologyEngine.maxTankNameLength)
        XCTAssertNil(validate(draft))

        draft.tankName = String(repeating: "魚", count: EcologyEngine.maxTankNameLength + 1)
        XCTAssertEqual(validate(draft), .nameTooLong)
    }

    func testSurroundingWhitespaceDoesNotCountTowardNameLimit() {
        var draft = validDraft()
        draft.tankName = "  " + String(repeating: "魚", count: EcologyEngine.maxTankNameLength) + "  "
        XCTAssertNil(validate(draft))
    }

    // MARK: - 魚隻數量與容量

    func testZeroFishIsRejected() {
        var draft = validDraft()
        draft.fishCount = 0
        XCTAssertEqual(validate(draft), .noFish)
    }

    func testOverstockedTankIsRejectedWithMaxCount() {
        var draft = validDraft()
        draft.tankSize = .small
        draft.species = .goldfish
        draft.fishCount = 4
        draft.waterTemperature = 20.0
        XCTAssertEqual(validate(draft), .overstocked(maxCount: 3))

        draft.fishCount = 3
        XCTAssertNil(validate(draft), "小缸剛好養 3 尾金魚是可以的")
    }

    func testOverstockedBoundariesPerSpeciesAndTank() {
        var draft = validDraft()
        draft.species = .clownfish
        draft.waterTemperature = 26.5
        draft.fishCount = 9
        XCTAssertEqual(validate(draft), .overstocked(maxCount: 8))

        draft.fishCount = 8
        XCTAssertNil(validate(draft))

        draft.tankSize = .large
        draft.species = .guppy
        draft.waterTemperature = 26.0
        draft.fishCount = 25
        XCTAssertEqual(validate(draft), .overstocked(maxCount: 24))

        draft.fishCount = 24
        XCTAssertNil(validate(draft))
    }

    func testOverstockedMessageExplainsHowManyToRemove() {
        let draft = AquariumDraft(tankName: "太擠了", tankSize: .small, species: .goldfish, fishCount: 5, waterTemperature: 20.0, setupDate: date(2026, 12, 29, 19, 0))
        let issue = AquariumIssue.overstocked(maxCount: 3)
        let message = AquariumValidator.message(for: issue, draft: draft)

        XCTAssertTrue(message.contains("小型缸的空間是 6 單位"))
        XCTAssertTrue(message.contains("每尾金魚需要 2 單位"))
        XCTAssertTrue(message.contains("最多只能養 3 尾"))
        XCTAssertTrue(message.contains("目前有 5 尾"))
        XCTAssertTrue(message.contains("請減少 2 尾"))
        XCTAssertTrue(message.contains("換成更大的魚缸"))
        XCTAssertEqual(issue.title, "魚太多了！")
    }

    func testOverstockIsReportedBeforeEcologyImbalance() {
        // 小缸 7 尾孔雀魚、設備全關：先回報魚太多，而不是水質不足。
        let draft = AquariumDraft(tankName: "超載", tankSize: .small, species: .guppy, fishCount: 7, waterTemperature: 26.0, aerator: false, filter: false, livePlants: false, heater: false, setupDate: date(2026, 12, 29, 19, 0))
        XCTAssertEqual(validate(draft), .overstocked(maxCount: 6))
    }

    // MARK: - 生態平衡

    func testUnbalancedTankIsRejectedWithProblemList() {
        var draft = validDraft()
        draft.fishCount = 8
        draft.aerator = false
        draft.filter = false
        draft.livePlants = false
        // 中型缸、孔雀魚 8 尾、沒設備、26°C：氧氣 36、水質 41、舒適度 100。
        XCTAssertEqual(validate(draft), .unbalanced([.oxygen, .water]))
    }

    func testUnbalancedMessageListsValuesAndCoachTips() {
        let draft = AquariumDraft(tankName: "太陽缸", species: .guppy, fishCount: 8, waterTemperature: 26.0, aerator: false, filter: false, livePlants: false, heater: false, setupDate: date(2026, 12, 29, 19, 0))
        let report = EcologyEngine.report(for: draft)
        let issue = AquariumIssue.unbalanced(report.problems)
        let message = AquariumValidator.message(for: issue, draft: draft, report: report)

        XCTAssertTrue(message.contains("氧氣 36、水質 41 還沒達到 70 分的平衡線"))
        XCTAssertTrue(message.contains("教練建議："))
        XCTAssertTrue(message.contains("・打開「打氣石」：氧氣 +24，魚缸裡還會冒出氣泡"))
        XCTAssertTrue(message.contains("・打開「過濾器」：水質 +24"))
        XCTAssertFalse(message.contains("加熱棒"))
        XCTAssertEqual(issue.title, "魚缸還沒準備好")
    }

    func testUnbalancedIsReportedBeforeDates() {
        // 水質不足 + 創建魚缸日已經過了：先回報水質不足（提醒先調好生態）。
        var draft = validDraft()
        draft.aerator = false
        draft.filter = false
        draft.livePlants = false
        draft.fishCount = 8
        draft.setupDate = date(2026, 12, 29, 13, 0)
        XCTAssertEqual(validate(draft), .unbalanced([.oxygen, .water]))
    }

    func testMissingAeratorAloneIsUnbalancedOxygen() {
        var draft = validDraft()
        draft.fishCount = 8
        draft.aerator = false
        XCTAssertEqual(validate(draft), .unbalanced([.oxygen]))
    }

    // MARK: - 創建魚缸日

    func testSetupDateMustBeAtLeastOneHourLater() {
        var draft = validDraft()
        draft.setupDate = date(2026, 12, 29, 15, 0) // 剛好 1 小時後
        XCTAssertNil(validate(draft))

        draft.setupDate = date(2026, 12, 29, 14, 59, 59)
        XCTAssertEqual(validate(draft), .setupTooSoon)

        draft.setupDate = date(2026, 12, 29, 13, 0)
        XCTAssertEqual(validate(draft), .setupTooSoon)
    }

    func testSetupDateMustBeWithinThirtyDays() {
        var draft = validDraft()
        draft.setupDate = date(2027, 1, 28, 14, 0) // 剛好 30 天後
        XCTAssertNil(validate(draft))

        draft.setupDate = date(2027, 1, 28, 14, 0, 1)
        XCTAssertEqual(validate(draft), .setupTooFar)
    }

    // MARK: - 換水／保養日（MultiDatePicker）

    func testMaintenanceDatesWithinThirtyDaysPass() {
        var draft = validDraft()
        draft.maintenanceDates = [date(2026, 12, 31, 0, 0), date(2027, 1, 28, 14, 0)]
        XCTAssertNil(validate(draft))
    }

    func testMaintenanceDateBeyondThirtyDaysIsRejected() {
        var draft = validDraft()
        draft.maintenanceDates = [date(2026, 12, 31, 0, 0), date(2027, 1, 28, 14, 0, 1)]
        XCTAssertEqual(validate(draft), .maintenanceTooFar)
    }

    func testMaintenanceTooFarIsReportedBeforeNoteTooLong() {
        var draft = validDraft()
        draft.maintenanceDates = [date(2027, 2, 1, 0, 0)]
        draft.note = String(repeating: "好", count: 200)
        XCTAssertEqual(validate(draft), .maintenanceTooFar)
    }

    // MARK: - 備註

    func testNoteLongerThanLimitIsRejected() {
        var draft = validDraft()
        draft.note = String(repeating: "好", count: EcologyEngine.maxNoteLength)
        XCTAssertNil(validate(draft))

        draft.note = String(repeating: "好", count: EcologyEngine.maxNoteLength + 1)
        XCTAssertEqual(validate(draft), .noteTooLong)
    }

    // MARK: - 回報順序與訊息

    func testIssuesAreReportedInFieldOrder() {
        var draft = AquariumDraft(
            tankName: "",
            tankSize: .small,
            species: .goldfish,
            fishCount: 0,
            waterTemperature: 20.0,
            aerator: false,
            filter: false,
            livePlants: false,
            heater: false,
            setupDate: now.addingTimeInterval(-600),
            maintenanceDates: [now.addingTimeInterval(40 * 86_400)],
            note: String(repeating: "好", count: 200)
        )
        XCTAssertEqual(validate(draft), .missingName)

        draft.tankName = String(repeating: "魚", count: 20)
        XCTAssertEqual(validate(draft), .nameTooLong)

        draft.tankName = "小缸"
        XCTAssertEqual(validate(draft), .noFish)

        draft.fishCount = 4
        XCTAssertEqual(validate(draft), .overstocked(maxCount: 3))

        draft.fishCount = 3
        // 小缸金魚 3 尾、20°C、無設備：氧氣 32、水質 38、舒適度 91（水溫理想＋空間 100% 剛好 70 分）→ 只有氧氣與水質沒過。
        XCTAssertEqual(validate(draft), .unbalanced([.oxygen, .water]))

        draft.aerator = true
        draft.filter = true
        draft.livePlants = true
        draft.heater = true
        draft.waterTemperature = 20.0
        XCTAssertEqual(validate(draft), .setupTooSoon)

        draft.setupDate = now.addingTimeInterval(40 * 86_400)
        XCTAssertEqual(validate(draft), .setupTooFar)

        draft.setupDate = now.addingTimeInterval(2 * 3_600)
        XCTAssertEqual(validate(draft), .maintenanceTooFar)

        draft.maintenanceDates = []
        XCTAssertEqual(validate(draft), .noteTooLong)

        draft.note = "照顧備註"
        XCTAssertNil(validate(draft))
    }

    func testIssueTitlesAndMessagesAreHelpful() {
        let draft = validDraft()

        let missing = AquariumValidator.message(for: .missingName, draft: draft)
        XCTAssertTrue(missing.contains("魚缸取個名字"))

        let longName = AquariumValidator.message(for: .nameTooLong, draft: draft)
        XCTAssertTrue(longName.contains("14"))

        let noFish = AquariumValidator.message(for: .noFish, draft: draft)
        XCTAssertTrue(noFish.contains("至少要有 1 尾"))

        let tooSoon = AquariumValidator.message(for: .setupTooSoon, draft: draft)
        XCTAssertTrue(tooSoon.contains("1 小時"))

        let tooFar = AquariumValidator.message(for: .setupTooFar, draft: draft)
        XCTAssertTrue(tooFar.contains("30 天"))

        let maintenance = AquariumValidator.message(for: .maintenanceTooFar, draft: draft)
        XCTAssertTrue(maintenance.contains("換水／保養日"))
        XCTAssertTrue(maintenance.contains("30 天"))

        let note = AquariumValidator.message(for: .noteTooLong, draft: draft)
        XCTAssertTrue(note.contains("100"))

        XCTAssertEqual(AquariumIssue.missingName.title, "還差一個魚缸名字")
        XCTAssertEqual(AquariumIssue.setupTooSoon.title, "創建魚缸時間太近了")
        XCTAssertEqual(AquariumIssue.unbalanced([.oxygen]).title, "魚缸還沒準備好")
    }
}
