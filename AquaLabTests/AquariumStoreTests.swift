import XCTest
@testable import AquaLab

final class AquariumStoreTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var calendar: Calendar!

    override func setUp() {
        super.setUp()
        suiteName = "AquariumStoreTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Taipei")!
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        calendar = nil
        super.tearDown()
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    private func makeDraft(
        tankName: String = "小藍的家",
        tankSize: TankSize = .medium,
        species: FishSpecies = .guppy,
        fishCount: Int = 8,
        waterTemperature: Double? = nil,
        aerator: Bool = true,
        filter: Bool = true,
        livePlants: Bool = true,
        heater: Bool = false
    ) -> AquariumDraft {
        AquariumDraft(
            tankName: tankName,
            tankSize: tankSize,
            species: species,
            fishCount: fishCount,
            theme: .meadow,
            waterTemperature: waterTemperature ?? species.idealTemperature,
            lightBrightness: 80,
            ledTint: .aqua,
            aerator: aerator,
            filter: filter,
            livePlants: livePlants,
            heater: heater,
            setupDate: date(2026, 12, 30, 19, 0),
            maintenanceDates: [],
            note: ""
        )
    }

    private func makeRecord(draft: AquariumDraft, createdAt: Date = Date()) -> AquariumRecord {
        AquariumRecord(draft: draft, report: EcologyEngine.report(for: draft), createdAt: createdAt)
    }

    // MARK: - 基本存取

    func testNewStoreIsEmpty() {
        let store = AquariumStore(defaults: defaults)
        XCTAssertTrue(store.records.isEmpty)
        XCTAssertEqual(store.totalTanks, 0)
        XCTAssertEqual(store.totalFish, 0)
        XCTAssertEqual(store.threeStarTanks, 0)
    }

    func testAddInsertsNewestFirstAndReturnsRunningCount() {
        let store = AquariumStore(defaults: defaults)
        XCTAssertEqual(store.add(makeRecord(draft: makeDraft(tankName: "第一缸", fishCount: 10))), 1)
        XCTAssertEqual(store.add(makeRecord(draft: makeDraft(tankName: "第二缸", fishCount: 5))), 2)

        XCTAssertEqual(store.records.count, 2)
        XCTAssertEqual(store.records.first?.tankName, "第二缸", "最新的魚缸要放在最前面")
        XCTAssertEqual(store.totalTanks, 2)
        XCTAssertEqual(store.totalFish, 15)
    }

    func testRecordsPersistAcrossStoreInstances() {
        let record = makeRecord(draft: makeDraft(tankName: "小藍的家", fishCount: 8))
        let store = AquariumStore(defaults: defaults)
        store.add(record)

        let reloaded = AquariumStore(defaults: defaults)
        XCTAssertEqual(reloaded.records, [record])
        XCTAssertEqual(reloaded.totalFish, 8)
        XCTAssertEqual(reloaded.records.first?.tankName, "小藍的家")
    }

    func testStoreKeepsAtMostThirtyRecords() {
        let store = AquariumStore(defaults: defaults)
        for index in 0..<(AquariumStore.maxRecords + 8) {
            store.add(makeRecord(draft: makeDraft(tankName: "魚缸 \(index)"), createdAt: Date(timeIntervalSince1970: Double(index))))
        }

        XCTAssertEqual(store.records.count, AquariumStore.maxRecords)
        XCTAssertEqual(store.records.first?.tankName, "魚缸 \(AquariumStore.maxRecords + 7)", "最新的要保留")
        XCTAssertEqual(store.records.last?.tankName, "魚缸 8", "最舊的會被丟掉")
        XCTAssertEqual(AquariumStore(defaults: defaults).records.count, AquariumStore.maxRecords)
    }

    func testRemoveDeletesOnlyMatchingRecord() {
        let store = AquariumStore(defaults: defaults)
        let first = makeRecord(draft: makeDraft(tankName: "A"))
        let second = makeRecord(draft: makeDraft(tankName: "B"))
        store.add(first)
        store.add(second)

        store.remove(id: first.id)
        XCTAssertEqual(store.records.map(\.id), [second.id])
        XCTAssertEqual(AquariumStore(defaults: defaults).records.map(\.id), [second.id])
    }

    func testClearRemovesEverythingAndPersists() {
        let store = AquariumStore(defaults: defaults)
        store.add(makeRecord(draft: makeDraft(fishCount: 6)))
        store.add(makeRecord(draft: makeDraft(fishCount: 12)))
        store.clear()

        XCTAssertTrue(store.records.isEmpty)
        XCTAssertEqual(store.totalTanks, 0)
        XCTAssertEqual(store.totalFish, 0)
        XCTAssertTrue(AquariumStore(defaults: defaults).records.isEmpty)
    }

    func testCorruptedStorageFallsBackToEmptyWithoutCrashing() {
        defaults.set(Data("not json".utf8), forKey: AquariumStore.defaultStorageKey)
        let store = AquariumStore(defaults: defaults)
        XCTAssertTrue(store.records.isEmpty)
        // 壞資料不會讓 Store 無法再寫入。
        XCTAssertEqual(store.add(makeRecord(draft: makeDraft())), 1)
        XCTAssertEqual(store.records.count, 1)
    }

    // MARK: - 星等統計

    func testThreeStarTanksAreCounted() {
        let store = AquariumStore(defaults: defaults)

        // 2★：中型缸、孔雀魚 8 尾（87 分）。
        let twoStar = makeRecord(draft: makeDraft(tankName: "兩星缸", fishCount: 8))
        XCTAssertEqual(twoStar.stars, 2)
        XCTAssertEqual(twoStar.score, 87)

        // 3★：中型缸、孔雀魚 6 尾（88 分、使用率 50%）。
        let threeStar = makeRecord(draft: makeDraft(tankName: "三星缸", fishCount: 6))
        XCTAssertEqual(threeStar.stars, 3)
        XCTAssertEqual(threeStar.score, 88)

        // 1★：小型缸、金魚 3 尾、22°C、加熱棒開（77 分、三項都過關）。
        let oneStar = makeRecord(draft: makeDraft(tankName: "一星缸", tankSize: .small, species: .goldfish, fishCount: 3, waterTemperature: 22.0, heater: true))
        XCTAssertEqual(oneStar.stars, 1)
        XCTAssertEqual(oneStar.score, 77)

        store.add(oneStar)
        store.add(twoStar)
        store.add(threeStar)

        XCTAssertEqual(store.totalTanks, 3)
        XCTAssertEqual(store.totalFish, 3 + 8 + 6)
        XCTAssertEqual(store.threeStarTanks, 1)
    }

    // MARK: - 紀錄快照

    func testRecordCapturesDraftDetails() {
        let tint = TankTint(red: 1.0, green: 0.42, blue: 0.72)
        let photo = Data([0xAA, 0xBB, 0xCC])
        let draft = AquariumDraft(
            tankName: "  霓虹礁岩  ",
            tankSize: .medium,
            species: .clownfish,
            fishCount: 6,
            theme: .neon,
            waterTemperature: 26.5,
            lightBrightness: 100,
            ledTint: tint,
            aerator: true,
            filter: true,
            livePlants: true,
            heater: true,
            setupDate: date(2026, 12, 30, 19, 30),
            maintenanceDates: [date(2027, 1, 2, 0, 0), date(2026, 12, 31, 0, 0)],
            note: "  小丑魚喜歡 26.5°C  ",
            backdropPhotoData: photo
        )
        let report = EcologyEngine.report(for: draft)
        let createdAt = date(2026, 12, 29, 14, 0)
        let record = AquariumRecord(draft: draft, report: report, createdAt: createdAt)

        XCTAssertEqual(record.tankName, "霓虹礁岩")
        XCTAssertEqual(record.note, "小丑魚喜歡 26.5°C")
        XCTAssertEqual(record.tankSize, .medium)
        XCTAssertEqual(record.species, .clownfish)
        XCTAssertEqual(record.fishCount, 6)
        XCTAssertEqual(record.theme, .neon)
        XCTAssertEqual(record.waterTemperature, 26.5)
        XCTAssertEqual(record.lightBrightness, 100)
        XCTAssertEqual(record.ledTint, tint)
        XCTAssertTrue(record.aerator)
        XCTAssertTrue(record.filter)
        XCTAssertTrue(record.livePlants)
        XCTAssertTrue(record.heater)
        XCTAssertEqual(record.setupDate, date(2026, 12, 30, 19, 30))
        XCTAssertEqual(record.maintenanceDates, [date(2026, 12, 31, 0, 0), date(2027, 1, 2, 0, 0)], "換水日要由小到大")
        XCTAssertEqual(record.backdropPhotoData, photo)

        // 創建魚缸當下的健檢數字：氧氣 92−9=83、水質 82−6=76、舒適度 100（加熱棒＋水草）→ 86 分 2★。
        XCTAssertEqual(record.oxygen, 83)
        XCTAssertEqual(record.waterQuality, 76)
        XCTAssertEqual(record.comfort, 100)
        XCTAssertEqual(record.score, 86)
        XCTAssertEqual(record.stars, 2)

        XCTAssertEqual(record.residentsText, "小丑魚 × 6")
        XCTAssertEqual(record.layoutText, "中型缸・霓虹礁岩")
        XCTAssertEqual(record.equipmentText, "打氣石、過濾器、水草、加熱棒")
        XCTAssertEqual(record.loadRatio, 0.75, accuracy: 0.0001)

        // 水族館縮圖用的設定
        let configuration = record.tankConfiguration
        XCTAssertEqual(configuration.tankSize, .medium)
        XCTAssertEqual(configuration.species, .clownfish)
        XCTAssertEqual(configuration.fishCount, 6)
        XCTAssertEqual(configuration.theme, .neon)
        XCTAssertEqual(configuration.waterTemperature, 26.5)
        XCTAssertEqual(configuration.lightBrightness, 100)
        XCTAssertEqual(configuration.ledTint, tint)
        XCTAssertTrue(configuration.heater)
        XCTAssertEqual(configuration.backdropPhotoData, photo)
    }

    func testRecordWithNoEquipmentSaysNone() {
        let draft = makeDraft(aerator: false, filter: false, livePlants: false, heater: false)
        let record = makeRecord(draft: draft)
        XCTAssertEqual(record.equipmentText, "無")
        XCTAssertTrue(record.maintenanceDates.isEmpty)
        XCTAssertNil(record.backdropPhotoData)
    }

    func testRecordWithPhotoPersistsAcrossStoreInstances() {
        var draft = makeDraft(tankName: "有照片的缸")
        draft.backdropPhotoData = Data([0x10, 0x20, 0x30])
        draft.ledTint = TankTint(red: 0.6, green: 0.55, blue: 1.0)
        let record = makeRecord(draft: draft)

        let store = AquariumStore(defaults: defaults)
        store.add(record)

        let reloaded = AquariumStore(defaults: defaults)
        XCTAssertEqual(reloaded.records, [record])
        XCTAssertEqual(reloaded.records.first?.backdropPhotoData, Data([0x10, 0x20, 0x30]))
        XCTAssertEqual(reloaded.records.first?.ledTint, TankTint(red: 0.6, green: 0.55, blue: 1.0))
    }
}
