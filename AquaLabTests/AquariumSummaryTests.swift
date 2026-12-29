import XCTest
@testable import AquaLab

final class AquariumSummaryTests: XCTestCase {
    private var calendar: Calendar!

    override func setUp() {
        super.setUp()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Taipei")!
        calendar.locale = Locale(identifier: "zh_TW")
        self.calendar = calendar
    }

    private func makeDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    private var now: Date { makeDate(2026, 12, 29, 14, 0) }

    /// 中型缸、孔雀魚 8 尾、自然草原、26°C、80%、基本設備、兩天換水日：87 分 ★★☆。
    private func galaDraft() -> AquariumDraft {
        AquariumDraft(
            tankName: " 小藍的家 ",
            tankSize: .medium,
            species: .guppy,
            fishCount: 8,
            theme: .meadow,
            waterTemperature: 26.0,
            lightBrightness: 80,
            ledTint: .aqua,
            aerator: true,
            filter: true,
            livePlants: true,
            heater: false,
            setupDate: makeDate(2026, 12, 29, 15, 30),
            maintenanceDates: [makeDate(2027, 1, 2, 0, 0), makeDate(2026, 12, 31, 0, 0)],
            note: " 三天換一次水 "
        )
    }

    // MARK: - 日期時間文字

    func testTimeTextPadsSingleDigits() {
        XCTAssertEqual(AquariumSummary.timeText(for: makeDate(2026, 12, 29, 9, 5), calendar: calendar), "09:05")
        XCTAssertEqual(AquariumSummary.timeText(for: makeDate(2026, 12, 29, 15, 30), calendar: calendar), "15:30")
    }

    func testDayText() {
        XCTAssertEqual(AquariumSummary.dayText(for: makeDate(2026, 12, 30, 0, 0), calendar: calendar), "12月30日")
    }

    func testDateTimeTextForTodayTomorrowAndLater() {
        XCTAssertEqual(AquariumSummary.dateTimeText(for: makeDate(2026, 12, 29, 15, 30), now: now, calendar: calendar), "今天 15:30")
        XCTAssertEqual(AquariumSummary.dateTimeText(for: makeDate(2026, 12, 30, 9, 5), now: now, calendar: calendar), "明天 09:05")
        XCTAssertEqual(AquariumSummary.dateTimeText(for: makeDate(2027, 1, 2, 10, 15), now: now, calendar: calendar), "1月2日 10:15")
    }

    // MARK: - 換水日

    func testMaintenanceTextForNoDates() {
        XCTAssertEqual(AquariumSummary.maintenanceText(for: [] as [Date], calendar: calendar), "尚未安排")
        var draft = galaDraft()
        draft.maintenanceDates = []
        XCTAssertEqual(AquariumSummary.maintenanceText(for: draft, calendar: calendar), "尚未安排")
    }

    func testMaintenanceTextListsUpToFourDays() {
        let draft = galaDraft()
        // 日期會由小到大排序：12/31、1/2。
        XCTAssertEqual(AquariumSummary.maintenanceText(for: draft, calendar: calendar), "12月31日、1月2日（共 2 天）")
    }

    func testMaintenanceTextSummarisesMoreThanFourDays() {
        let dates = [
            makeDate(2026, 12, 31, 0, 0),
            makeDate(2027, 1, 1, 0, 0),
            makeDate(2027, 1, 2, 0, 0),
            makeDate(2027, 1, 3, 0, 0),
            makeDate(2027, 1, 4, 0, 0),
        ]
        XCTAssertEqual(AquariumSummary.maintenanceText(for: dates, calendar: calendar), "12月31日 起 5 天")
    }

    // MARK: - 健檢文字

    func testMeterAndScoreText() {
        let report = EcologyEngine.report(for: galaDraft())
        XCTAssertEqual(AquariumSummary.metersText(for: report), "氧氣 84・水質 77・舒適度 100")
        XCTAssertEqual(AquariumSummary.scoreText(for: report), "87 分（★★☆）")
    }

    // MARK: - 造景清單

    func testScapeText() {
        let draft = galaDraft()
        let report = EcologyEngine.report(for: draft)
        let text = AquariumSummary.scapeText(for: draft, report: report, now: now, calendar: calendar)

        let expected = """
        【AquaLab 水族造景實驗室】
        🐠 魚缸：小藍的家
        尺寸：中型缸（12 空間單位）｜主題：自然草原
        魚種：孔雀魚 × 8（空間使用 67%）
        環境：水溫 26.0°C・LED 亮度 80%・打氣石、過濾器、水草
        創建魚缸日：今天 15:30
        換水／保養日：12月31日、1月2日（共 2 天）
        背景照片：無
        備註：三天換一次水
        生態評分：87 分（★★☆）
        氧氣 84・水質 77・舒適度 100
        """
        XCTAssertEqual(text, expected)
    }

    func testScapeTextOmitsEmptyOptionalLinesAndShowsPhoto() {
        let draft = AquariumDraft(
            tankName: "復古缸",
            tankSize: .large,
            species: .goldfish,
            fishCount: 3,
            theme: .zen,
            waterTemperature: 20.0,
            lightBrightness: 70,
            ledTint: TankTint(red: 1.0, green: 0.80, blue: 0.48),
            aerator: true,
            filter: true,
            livePlants: true,
            heater: false,
            setupDate: makeDate(2026, 12, 30, 15, 0),
            maintenanceDates: [],
            note: "",
            backdropPhotoData: Data([0x01, 0x02])
        )
        let report = EcologyEngine.report(for: draft)
        let text = AquariumSummary.scapeText(for: draft, report: report, now: now, calendar: calendar)

        XCTAssertTrue(text.contains("尺寸：大型缸（24 空間單位）｜主題：日式枯山水"))
        XCTAssertTrue(text.contains("魚種：金魚 × 3（空間使用 25%）"))
        XCTAssertTrue(text.contains("環境：水溫 20.0°C・LED 亮度 70%・打氣石、過濾器、水草"))
        XCTAssertTrue(text.contains("創建魚缸日：明天 15:00"))
        XCTAssertTrue(text.contains("換水／保養日：尚未安排"))
        XCTAssertTrue(text.contains("背景照片：有"))
        XCTAssertFalse(text.contains("備註："))
        XCTAssertTrue(text.contains("生態評分：91 分（★★★）"))
        XCTAssertTrue(text.contains("氧氣 92・水質 82・舒適度 100"))
    }

    // MARK: - Alert 訊息

    func testConfirmationMessage() {
        let draft = galaDraft()
        let report = EcologyEngine.report(for: draft)
        let message = AquariumSummary.confirmationMessage(for: draft, report: report, now: now, calendar: calendar)

        let expected = """
        🐠 小藍的家
        中型缸・自然草原・孔雀魚 × 8
        空間使用：67%（上限 12 尾）
        創建魚缸日：今天 15:30
        換水／保養日：12月31日、1月2日（共 2 天）
        生態評分：87 分（★★☆）
        氧氣 84・水質 77・舒適度 100
        """
        XCTAssertEqual(message, expected)
    }

    func testSuccessMessage() {
        let draft = galaDraft()
        let report = EcologyEngine.report(for: draft)
        let record = AquariumRecord(draft: draft, report: report, createdAt: now)
        let message = AquariumSummary.successMessage(for: record, tanks: 3, now: now, calendar: calendar)

        let expected = """
        「小藍的家」創建魚缸成功！🎉
        中型缸・自然草原・孔雀魚 × 8
        創建魚缸日：今天 15:30
        換水／保養日：12月31日、1月2日（共 2 天）
        生態評分：87 分（★★☆）
        氧氣 84・水質 77・舒適度 100
        我的水族館：+1 座（累計 3 座）
        """
        XCTAssertEqual(message, expected)
    }

    func testSuccessMessageWithoutMaintenanceDates() {
        var draft = galaDraft()
        draft.maintenanceDates = []
        let record = AquariumRecord(draft: draft, report: EcologyEngine.report(for: draft), createdAt: now)
        let message = AquariumSummary.successMessage(for: record, tanks: 1, now: now, calendar: calendar)
        XCTAssertTrue(message.contains("換水／保養日：尚未安排"))
        XCTAssertTrue(message.contains("我的水族館：+1 座（累計 1 座）"))
    }
}
