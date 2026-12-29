import XCTest
@testable import AquaLab

/// 可重現的亂數產生器（SplitMix64），讓隨機造景的測試有固定結果。
private struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

final class ScapeRandomizerTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Taipei")!
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    private var now: Date { date(2026, 12, 29, 14, 0) }

    private func baseDraft() -> AquariumDraft {
        AquariumDraft(
            tankName: "小藍的家",
            tankSize: .small,
            species: .goldfish,
            fishCount: 3,
            theme: .wreck,
            waterTemperature: 22.0,
            lightBrightness: 30,
            ledTint: .coral,
            aerator: false,
            filter: false,
            livePlants: false,
            heater: false,
            setupDate: date(2026, 12, 29, 19, 0),
            maintenanceDates: [date(2026, 12, 31, 0, 0), date(2027, 1, 2, 0, 0)],
            note: "三天換一次水",
            backdropPhotoData: Data([0x01, 0x02, 0x03])
        )
    }

    func testRandomizePreservesAquariumContextFields() {
        let base = baseDraft()
        var generator = SeededGenerator(seed: 7)
        let result = ScapeRandomizer.randomize(base, using: &generator)

        XCTAssertEqual(result.tankName, base.tankName)
        XCTAssertEqual(result.setupDate, base.setupDate)
        XCTAssertEqual(result.maintenanceDates, base.maintenanceDates)
        XCTAssertEqual(result.note, base.note)
        XCTAssertEqual(result.backdropPhotoData, base.backdropPhotoData)
    }

    func testRandomizeAlwaysTurnsOnEssentialEquipment() {
        let base = baseDraft()
        var generator = SeededGenerator(seed: 11)
        for _ in 0..<100 {
            let result = ScapeRandomizer.randomize(base, using: &generator)
            XCTAssertTrue(result.aerator, "隨機造景一律開打氣石")
            XCTAssertTrue(result.filter, "隨機造景一律開過濾器")
            XCTAssertTrue(result.livePlants, "隨機造景一律開水草")
        }
    }

    func testRandomizeProducesOnlyValidAndBalancedAquariumsAcrossManySeeds() {
        let base = baseDraft()
        var generator = SeededGenerator(seed: 42)
        var seenTanks = Set<TankSize>()
        var seenSpecies = Set<FishSpecies>()
        var seenThemes = Set<AquariumTheme>()
        var seenTints = Set<TankTint>()
        var seenBrightness = Set<Double>()
        var sawHeaterOn = false
        var sawHeaterOff = false
        var sawThreeStars = false

        for _ in 0..<300 {
            let result = ScapeRandomizer.randomize(base, using: &generator)
            let report = EcologyEngine.report(for: result)

            XCTAssertGreaterThanOrEqual(result.fishCount, 1)
            XCTAssertLessThanOrEqual(result.fishCount, EcologyEngine.maxFishCount)
            XCTAssertLessThanOrEqual(result.fishCount, EcologyEngine.maxFishCount(tank: result.tankSize, species: result.species))
            XCTAssertLessThanOrEqual(report.loadRatio, 0.85 + 0.0001, "隨機造景最多用到 85% 的空間")
            XCTAssertLessThanOrEqual(abs(result.waterTemperature - result.species.idealTemperature), 0.5 + 0.0001, "水溫要在理想值 ±0.5°C 內")

            // 最重要的性質：隨機造景一定平衡、一定落在理想水溫附近，可以直接創建魚缸。
            XCTAssertTrue(report.isBalanced, "\(result.tankSize.title) \(result.species.title) × \(result.fishCount) 應該要平衡")
            XCTAssertGreaterThanOrEqual(report.stars, 1)
            XCTAssertNil(AquariumValidator.validate(result, now: now, calendar: calendar))

            seenTanks.insert(result.tankSize)
            seenSpecies.insert(result.species)
            seenThemes.insert(result.theme)
            seenTints.insert(result.ledTint)
            seenBrightness.insert(result.lightBrightness)
            if result.heater { sawHeaterOn = true } else { sawHeaterOff = true }
            if report.stars == 3 { sawThreeStars = true }
        }

        XCTAssertEqual(seenTanks.count, TankSize.allCases.count)
        XCTAssertEqual(seenSpecies.count, FishSpecies.allCases.count)
        XCTAssertEqual(seenThemes.count, AquariumTheme.allCases.count)
        XCTAssertEqual(seenTints, Set(TankTint.ledPalette))
        XCTAssertEqual(seenBrightness, [50, 60, 70, 80, 90, 100])
        XCTAssertTrue(sawHeaterOn)
        XCTAssertTrue(sawHeaterOff)
        XCTAssertTrue(sawThreeStars, "300 次隨機應該有機會骰到三星缸")
    }

    func testRandomizeIsDeterministicForTheSameSeed() {
        let base = baseDraft()
        var first = SeededGenerator(seed: 2026)
        var second = SeededGenerator(seed: 2026)
        XCTAssertEqual(ScapeRandomizer.randomize(base, using: &first), ScapeRandomizer.randomize(base, using: &second))
    }

    func testRandomizeActuallyChangesTheDraft() {
        let base = baseDraft()
        var generator = SeededGenerator(seed: 99)
        let results = (0..<20).map { _ in ScapeRandomizer.randomize(base, using: &generator) }
        XCTAssertTrue(results.contains { $0 != base })
    }
}
