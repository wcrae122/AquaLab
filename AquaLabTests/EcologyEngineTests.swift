import XCTest
@testable import AquaLab

final class EcologyEngineTests: XCTestCase {
    /// 中型缸、孔雀魚 8 尾、26°C、打氣石＋過濾器＋水草、沒開加熱棒：可以創建魚缸但只有 2★。
    private func defaultReport() -> EcologyReport {
        EcologyEngine.report(tank: .medium, species: .guppy, fishCount: 8, waterTemperature: 26.0, aerator: true, filter: true, livePlants: true, heater: false)
    }

    // MARK: - 預設範例

    func testDefaultTankIsBalancedButOnlyTwoStars() {
        let report = defaultReport()

        // 氧氣 38 + 6 + 24 + 14 + 10 − 8×1.0 = 84
        XCTAssertEqual(report.oxygen, 84)
        // 水質 42 + 4 + 24 + 12 − 8×0.6 = 77.2 → 77
        XCTAssertEqual(report.waterQuality, 77)
        // 舒適度 100（水溫理想）×0.7 + 100（空間 67% 很寬鬆）×0.3 + 水草 4 → 104 → 100
        XCTAssertEqual(report.comfort, 100)
        // 平均 (84 + 77 + 100) / 3 = 87
        XCTAssertEqual(report.score, 87)
        XCTAssertEqual(report.stars, 2)
        XCTAssertTrue(report.problems.isEmpty)
        XCTAssertTrue(report.isBalanced)
        XCTAssertEqual(report.loadRatio, 8.0 / 12.0, accuracy: 0.0001)
        XCTAssertEqual(report.capacity, 12)
        XCTAssertEqual(report.maxFishCount, 12)
        XCTAssertEqual(report.value(for: .oxygen), 84)
        XCTAssertEqual(report.value(for: .water), 77)
        XCTAssertEqual(report.value(for: .comfort), 100)
    }

    func testReportForDraftMatchesDirectReport() {
        let draft = AquariumDraft(tankName: "小藍的家")
        XCTAssertEqual(EcologyEngine.report(for: draft), defaultReport())
    }

    // MARK: - 星等

    func testFewerGuppiesEarnThreeStars() {
        // 孔雀魚 6 尾：氧氣 86、水質 78.4→78、舒適度 100 → 平均 88.0 → 3★（使用率 50%）
        let report = EcologyEngine.report(tank: .medium, species: .guppy, fishCount: 6, waterTemperature: 26.0, aerator: true, filter: true, livePlants: true, heater: false)

        XCTAssertEqual(report.oxygen, 86)
        XCTAssertEqual(report.waterQuality, 78)
        XCTAssertEqual(report.comfort, 100)
        XCTAssertEqual(report.score, 88)
        XCTAssertEqual(report.stars, 3)
        XCTAssertEqual(report.loadRatio, 0.5, accuracy: 0.0001)
    }

    func testLargeZenTankWithThreeGoldfishIsThreeStars() {
        // 大型缸、金魚 3 尾、20°C：氧氣 92、水質 82.25→82、舒適度 100 → 平均 91.33→91 → 3★
        let report = EcologyEngine.report(tank: .large, species: .goldfish, fishCount: 3, waterTemperature: 20.0, aerator: true, filter: true, livePlants: true, heater: false)

        XCTAssertEqual(report.oxygen, 92)
        XCTAssertEqual(report.waterQuality, 82)
        XCTAssertEqual(report.comfort, 100)
        XCTAssertEqual(report.score, 91)
        XCTAssertEqual(report.stars, 3)
        XCTAssertEqual(report.loadRatio, 0.25, accuracy: 0.0001)
        XCTAssertEqual(report.maxFishCount, 12)
    }

    func testBalancedTankWithLowScoreIsOneStar() {
        // 小型缸、金魚 3 尾（空間 100%）、22°C、加熱棒開、水草開：
        // 氧氣 38+0+24+14+10−6 = 80；水質 42+0+24+12−3.75 = 74.25→74；
        // 舒適度 溫度分(100−2×18=64)×0.7=44.8 + 空間分 70×0.3=21 + 加熱棒 6 + 水草 4 = 75.8→76
        // 平均 (80+74+76)/3 = 76.67→77 → 1★（不到 78）
        let report = EcologyEngine.report(tank: .small, species: .goldfish, fishCount: 3, waterTemperature: 22.0, aerator: true, filter: true, livePlants: true, heater: true)

        XCTAssertEqual(report.oxygen, 80)
        XCTAssertEqual(report.waterQuality, 74)
        XCTAssertEqual(report.comfort, 76)
        XCTAssertEqual(report.score, 77)
        XCTAssertEqual(report.stars, 1)
        XCTAssertTrue(report.problems.isEmpty)
    }

    func testFullStockingCannotEarnThreeStars() {
        // 孔雀魚 12 尾（空間 100%）：氧氣 80、水質 74.8→75、舒適度 70×0.7+70×0.3+4=95 → 平均 83.33→83 → 2★
        let report = EcologyEngine.report(tank: .medium, species: .guppy, fishCount: 12, waterTemperature: 26.0, aerator: true, filter: true, livePlants: true, heater: false)

        XCTAssertEqual(report.oxygen, 80)
        XCTAssertEqual(report.waterQuality, 75)
        XCTAssertEqual(report.comfort, 95)
        XCTAssertEqual(report.score, 83)
        XCTAssertEqual(report.loadRatio, 1.0, accuracy: 0.0001)
        XCTAssertEqual(report.stars, 2, "空間使用率超過 75% 就不能拿三星")

        let tips = EcologyEngine.threeStarTips(for: report)
        XCTAssertTrue(tips.contains { $0.contains("75%") })
        XCTAssertTrue(tips.contains { $0.contains("88") })
    }

    func testThreeStarTipMentionsScoreWhenOnlyScoreIsShort() {
        // 預設缸（8 尾孔雀魚）：空間使用 67% 已低於 75%，但平均 87 分還差 1 分才三星 → 只提示分數。
        let report = defaultReport()
        let tips = EcologyEngine.threeStarTips(for: report)

        XCTAssertEqual(tips.count, 1)
        XCTAssertTrue(tips[0].contains("88"))
        XCTAssertTrue(tips[0].contains("87"))
        XCTAssertFalse(tips[0].contains("75%"))
    }

    func testThreeStarTipsAreEmptyForThreeStarTank() {
        let report = EcologyEngine.report(tank: .medium, species: .guppy, fishCount: 6, waterTemperature: 26.0, aerator: true, filter: true, livePlants: true, heater: false)
        XCTAssertTrue(EcologyEngine.threeStarTips(for: report).isEmpty)
    }

    // MARK: - 未達標的三項指標

    func testNoEquipmentLeavesOxygenAndWaterBelowThreshold() {
        // 中型缸、孔雀魚 8 尾、沒開任何設備、26°C：
        // 氧氣 38+6−8 = 36；水質 42+4−4.8 = 41.2→41；舒適度 70+30 = 100
        let report = EcologyEngine.report(tank: .medium, species: .guppy, fishCount: 8, waterTemperature: 26.0, aerator: false, filter: false, livePlants: false, heater: false)

        XCTAssertEqual(report.oxygen, 36)
        XCTAssertEqual(report.waterQuality, 41)
        XCTAssertEqual(report.comfort, 100)
        XCTAssertEqual(report.score, 59)
        XCTAssertEqual(report.stars, 0)
        XCTAssertEqual(report.problems, [.oxygen, .water])
        XCTAssertFalse(report.isBalanced)
    }

    func testMissingAeratorAloneBlocksOpening() {
        // 中型缸、孔雀魚 8 尾、過濾器＋水草、沒打氣石：氧氣 38+6+14+10−8 = 60
        let report = EcologyEngine.report(tank: .medium, species: .guppy, fishCount: 8, waterTemperature: 26.0, aerator: false, filter: true, livePlants: true, heater: false)

        XCTAssertEqual(report.oxygen, 60)
        XCTAssertEqual(report.waterQuality, 77)
        XCTAssertEqual(report.comfort, 100)
        XCTAssertEqual(report.problems, [.oxygen])
        XCTAssertEqual(report.stars, 0)
        XCTAssertEqual(report.score, 79)
    }

    func testWaterTemperatureOutsideComfortZoneCostsComfortScore() {
        // 水溫 29°C、孔雀魚理想 26°C：溫度分 100−3×18 = 46；舒適度 46×0.7 + 30 + 4 = 66.2→66
        let hot = EcologyEngine.report(tank: .medium, species: .guppy, fishCount: 8, waterTemperature: 29.0, aerator: true, filter: true, livePlants: true, heater: false)

        XCTAssertEqual(hot.comfort, 66)
        XCTAssertEqual(hot.problems, [.comfort])
        XCTAssertEqual(hot.stars, 0)
        XCTAssertEqual(hot.score, 76)

        // 打開加熱棒：舒適度 +6 → 72.2→72，三項都過關，平均 77.67→78 → 2★
        let warm = EcologyEngine.report(tank: .medium, species: .guppy, fishCount: 8, waterTemperature: 29.0, aerator: true, filter: true, livePlants: true, heater: true)

        XCTAssertEqual(warm.comfort, 72)
        XCTAssertTrue(warm.problems.isEmpty)
        XCTAssertEqual(warm.score, 78)
        XCTAssertEqual(warm.stars, 2)
    }

    func testWaterTemperatureIsClampedAndSnappedBeforeScoring() {
        XCTAssertEqual(EcologyEngine.clampedTemperature(5), 18.0)
        XCTAssertEqual(EcologyEngine.clampedTemperature(99), 30.0)
        XCTAssertEqual(EcologyEngine.clampedTemperature(26.3), 26.5)
        XCTAssertEqual(EcologyEngine.clampedTemperature(26.2), 26.0)
        XCTAssertEqual(EcologyEngine.clampedTemperature(26.25), 26.5)

        // 超出範圍的水溫會先用夾值後的溫度計分：26.1 對齊成 26.0，5.0 夾成 18.0。
        let normal = EcologyEngine.report(tank: .medium, species: .guppy, fishCount: 8, waterTemperature: 26.0, aerator: true, filter: true, livePlants: true, heater: false)
        let snapped = EcologyEngine.report(tank: .medium, species: .guppy, fishCount: 8, waterTemperature: 26.1, aerator: true, filter: true, livePlants: true, heater: false)
        XCTAssertEqual(normal, snapped)

        let belowRange = EcologyEngine.report(tank: .medium, species: .guppy, fishCount: 8, waterTemperature: 5.0, aerator: true, filter: true, livePlants: true, heater: false)
        let atMinimum = EcologyEngine.report(tank: .medium, species: .guppy, fishCount: 8, waterTemperature: 18.0, aerator: true, filter: true, livePlants: true, heater: false)
        XCTAssertEqual(belowRange, atMinimum)
        // 18°C 對孔雀魚（理想 26°C）來說太冷：溫度分 0 → 舒適度 0×0.7 + 30 + 4 = 34。
        XCTAssertEqual(atMinimum.comfort, 34)
        XCTAssertEqual(atMinimum.problems, [.comfort])
        XCTAssertEqual(atMinimum.score, 65)
    }

    // MARK: - 魚種特性

    func testCleanerShrimpBoostsOxygenAndWaterQuality() {
        // 小型缸、清潔蝦 6 尾、25.5°C、基本設備全開：
        // 氧氣 38+0+24+14+10+8−6×0.5 = 91；水質 42+0+24+12+16−6×0.25 = 92.5→93；舒適度 100 → 平均 94.67→95
        let report = EcologyEngine.report(tank: .small, species: .shrimp, fishCount: 6, waterTemperature: 25.5, aerator: true, filter: true, livePlants: true, heater: false)

        XCTAssertEqual(report.oxygen, 91)
        XCTAssertEqual(report.waterQuality, 93)
        XCTAssertEqual(report.comfort, 100)
        XCTAssertEqual(report.score, 95)
        XCTAssertEqual(report.stars, 3)
        XCTAssertEqual(report.maxFishCount, 12)
    }

    func testGoldfishPollutesMoreThanGuppy() {
        // 中型缸、6 尾、設備全開、水溫各自理想值：金魚的水質比孔雀魚低。
        let guppy = EcologyEngine.report(tank: .medium, species: .guppy, fishCount: 6, waterTemperature: 26.0, aerator: true, filter: true, livePlants: true, heater: false)
        let goldfish = EcologyEngine.report(tank: .medium, species: .goldfish, fishCount: 6, waterTemperature: 20.0, aerator: true, filter: true, livePlants: true, heater: false)

        XCTAssertEqual(guppy.waterQuality, 78)     // 82 − 3.6 = 78.4 → 78
        XCTAssertEqual(goldfish.waterQuality, 75)  // 82 − 7.5 = 74.5 → 75
        XCTAssertLessThan(goldfish.waterQuality, guppy.waterQuality)
    }

    func testClownfishNeedsWarmerWaterThanGoldfish() {
        let clownfish = EcologyEngine.report(tank: .medium, species: .clownfish, fishCount: 6, waterTemperature: 20.0, aerator: true, filter: true, livePlants: true, heater: false)
        // 小丑魚理想 26.5°C，20°C 差 6.5 → 溫度分 0 → 舒適度 0 + 30 + 4 = 34
        XCTAssertEqual(clownfish.comfort, 34)
        XCTAssertTrue(clownfish.problems.contains(.comfort))
    }

    // MARK: - 夾值與容量

    func testFishCountIsClampedForScoring() {
        XCTAssertEqual(EcologyEngine.clampedFishCount(-5), 1)
        XCTAssertEqual(EcologyEngine.clampedFishCount(0), 1)
        XCTAssertEqual(EcologyEngine.clampedFishCount(24), 24)
        XCTAssertEqual(EcologyEngine.clampedFishCount(99), 24)

        // 0 尾與 1 尾的計分相同（引擎夾在 1...24）。
        let zero = EcologyEngine.report(tank: .medium, species: .guppy, fishCount: 0, waterTemperature: 26.0, aerator: true, filter: true, livePlants: true, heater: false)
        let one = EcologyEngine.report(tank: .medium, species: .guppy, fishCount: 1, waterTemperature: 26.0, aerator: true, filter: true, livePlants: true, heater: false)
        XCTAssertEqual(zero, one)
        XCTAssertEqual(one.oxygen, 91)   // 92 − 1
        XCTAssertEqual(one.waterQuality, 81) // 82 − 0.6 = 81.4 → 81
        XCTAssertEqual(one.comfort, 100)
    }

    func testBrightnessIsClampedAndSnapped() {
        XCTAssertEqual(EcologyEngine.clampedBrightness(5), 20)
        XCTAssertEqual(EcologyEngine.clampedBrightness(20), 20)
        XCTAssertEqual(EcologyEngine.clampedBrightness(250), 100)
        XCTAssertEqual(EcologyEngine.clampedBrightness(84), 80)
        XCTAssertEqual(EcologyEngine.clampedBrightness(85), 90)
        XCTAssertEqual(EcologyEngine.clampedBrightness(95), 100)
    }

    func testMaxFishCountTable() {
        XCTAssertEqual(EcologyEngine.maxFishCount(tank: .small, species: .guppy), 6)
        XCTAssertEqual(EcologyEngine.maxFishCount(tank: .small, species: .neon), 6)
        XCTAssertEqual(EcologyEngine.maxFishCount(tank: .small, species: .goldfish), 3)
        XCTAssertEqual(EcologyEngine.maxFishCount(tank: .small, species: .clownfish), 4)
        XCTAssertEqual(EcologyEngine.maxFishCount(tank: .small, species: .shrimp), 12)
        XCTAssertEqual(EcologyEngine.maxFishCount(tank: .medium, species: .goldfish), 6)
        XCTAssertEqual(EcologyEngine.maxFishCount(tank: .medium, species: .clownfish), 8)
        XCTAssertEqual(EcologyEngine.maxFishCount(tank: .large, species: .guppy), 24)
        XCTAssertEqual(EcologyEngine.maxFishCount(tank: .large, species: .goldfish), 12)
        XCTAssertEqual(EcologyEngine.maxFishCount(tank: .large, species: .clownfish), 16)
        XCTAssertEqual(EcologyEngine.maxFishCount(tank: .large, species: .shrimp), 48)
    }

    func testLoadRatio() {
        XCTAssertEqual(EcologyEngine.loadRatio(tank: .medium, species: .guppy, count: 8), 8.0 / 12.0, accuracy: 0.0001)
        XCTAssertEqual(EcologyEngine.loadRatio(tank: .small, species: .goldfish, count: 4), 8.0 / 6.0, accuracy: 0.0001)
        XCTAssertEqual(EcologyEngine.loadRatio(tank: .large, species: .clownfish, count: 12), 18.0 / 24.0, accuracy: 0.0001)
        XCTAssertEqual(EcologyEngine.loadRatio(tank: .medium, species: .shrimp, count: 0), 0, accuracy: 0.0001)
    }

    // MARK: - 文字

    func testFormattingHelpers() {
        XCTAssertEqual(EcologyEngine.temperatureText(26), "26.0°C")
        XCTAssertEqual(EcologyEngine.temperatureText(26.5), "26.5°C")
        XCTAssertEqual(EcologyEngine.percentText(8.0 / 12.0), "67%")
        XCTAssertEqual(EcologyEngine.percentText(0.5), "50%")
        XCTAssertEqual(EcologyEngine.percentText(1.0), "100%")
        XCTAssertEqual(EcologyEngine.starText(3), "★★★")
        XCTAssertEqual(EcologyEngine.starText(2), "★★☆")
        XCTAssertEqual(EcologyEngine.starText(1), "★☆☆")
        XCTAssertEqual(EcologyEngine.starText(0), "☆☆☆")
        XCTAssertEqual(EcologyEngine.starText(9), "★★★")
        XCTAssertEqual(EcologyEngine.starText(-2), "☆☆☆")
    }

    // MARK: - 教練建議

    func testTipsCoverEveryLowMeterWithActionableAdvice() {
        // 中型缸、孔雀魚 8 尾、所有設備關閉、水溫 29°C → 氧氣 36、水質 41、舒適度 46×0.7+30=62.2→62
        let draft = AquariumDraft(
            tankName: "測試缸",
            tankSize: .medium,
            species: .guppy,
            fishCount: 8,
            theme: .meadow,
            waterTemperature: 29.0,
            lightBrightness: 80,
            ledTint: .aqua,
            aerator: false,
            filter: false,
            livePlants: false,
            heater: false
        )
        let report = EcologyEngine.report(for: draft)
        XCTAssertEqual(report.problems, [.oxygen, .water, .comfort])

        let tips = EcologyEngine.tips(for: draft, report: report)
        let joined = tips.joined(separator: "\n")

        XCTAssertTrue(tips.contains("打開「打氣石」：氧氣 +24，魚缸裡還會冒出氣泡"))
        XCTAssertTrue(tips.contains("打開「過濾器」：氧氣 +14"))
        XCTAssertTrue(tips.contains("打開「過濾器」：水質 +24"))
        XCTAssertTrue(tips.contains("加入「水草」：氧氣 +10、水質 +12"))
        XCTAssertTrue(tips.contains("加入「水草」：水質 +12"))
        XCTAssertTrue(tips.contains("減少魚隻：每少 1 尾孔雀魚可以少消耗 1 氧氣"))
        XCTAssertTrue(tips.contains("換成更大的魚缸：缸體緩衝更高，氧氣基本分 +6～12"))
        XCTAssertTrue(tips.contains("換成清潔蝦：自帶水質 +16，或減少魚隻"))
        XCTAssertTrue(tips.contains("把水溫調到 26.0°C：這是孔雀魚最舒服的溫度"))
        XCTAssertTrue(tips.contains("打開「加熱棒」：舒適度 +6"))
        XCTAssertTrue(tips.contains("加入「水草」：舒適度 +4"))
        XCTAssertTrue(joined.contains("26.0°C"))
        XCTAssertFalse(joined.contains("75%"), "預設 67% 空間很寬鬆，不該出現減少魚隻的舒適度建議")
    }

    func testTipsForBalancedTankAreEmpty() {
        let draft = AquariumDraft(tankName: "小藍的家")
        let report = EcologyEngine.report(for: draft)
        XCTAssertTrue(EcologyEngine.tips(for: draft, report: report).isEmpty)
    }

    func testTipsIncludeSpaceAdviceWhenCrowded() {
        // 中型缸、孔雀魚 12 尾（空間 100%）、水溫 30°C（溫度分 100−4×18=28 → 28×0.7+21+4=44.6→45）→ 只有舒適度沒過
        let draft = AquariumDraft(tankName: "擁擠缸", fishCount: 12, waterTemperature: 30.0)
        let report = EcologyEngine.report(for: draft)
        XCTAssertEqual(report.problems, [.comfort])

        let tips = EcologyEngine.tips(for: draft, report: report)
        XCTAssertTrue(tips.contains { $0.contains("留點活動空間") && $0.contains("75%") })
        XCTAssertTrue(tips.contains { $0.contains("26.0°C") })
    }

    func testTipsForShrimpMentionReducingShrimp() {
        // 小型缸、清潔蝦 12 尾（容量上限）、沒開過濾器與水草：水質 42+0+16−3 = 55 → 水質不足
        let draft = AquariumDraft(
            tankName: "蝦缸",
            tankSize: .small,
            species: .shrimp,
            fishCount: 12,
            theme: .meadow,
            waterTemperature: 25.5,
            lightBrightness: 80,
            ledTint: .aqua,
            aerator: true,
            filter: false,
            livePlants: false,
            heater: false
        )
        let report = EcologyEngine.report(for: draft)
        XCTAssertTrue(report.problems.contains(.water))

        let tips = EcologyEngine.tips(for: draft, report: report)
        XCTAssertTrue(tips.contains("打開「過濾器」：水質 +24"))
        XCTAssertTrue(tips.contains("加入「水草」：水質 +12"))
        XCTAssertTrue(tips.contains { $0.contains("每少 1 尾清潔蝦可以少 0.25 的水質負擔") })
        XCTAssertFalse(tips.contains { $0.contains("換成清潔蝦") }, "已經是清潔蝦了，不該再建議換成清潔蝦")
    }
}
