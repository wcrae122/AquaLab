import Foundation

/// 魚缸健檢的三個指標。
enum EcologyMeter: String, CaseIterable, Hashable {
    case oxygen
    case water
    case comfort

    var title: String {
        switch self {
        case .oxygen: return "氧氣"
        case .water: return "水質"
        case .comfort: return "舒適度"
        }
    }

    var symbol: String {
        switch self {
        case .oxygen: return "wind"
        case .water: return "drop.fill"
        case .comfort: return "heart.fill"
        }
    }
}

/// 一次健檢的結果：三項指標、平均分、星等、空間使用率與未達標的項目。
struct EcologyReport: Equatable {
    let oxygen: Int
    let waterQuality: Int
    let comfort: Int
    /// 三項平均（四捨五入）。
    let score: Int
    /// 0 = 尚未平衡（三項沒有全部 ≥ 70，不能創建魚缸）；1–3 星。
    let stars: Int
    /// 魚隻數 × 每尾空間 ÷ 容量；大於 1 代表超量。
    let loadRatio: Double
    /// 魚缸容量（空間單位）。
    let capacity: Int
    /// 這個缸最多能養幾尾目前選的魚種。
    let maxFishCount: Int
    /// 未達 70 的指標（固定順序：氧氣 → 水質 → 舒適度）。
    let problems: [EcologyMeter]

    var isBalanced: Bool { problems.isEmpty }

    func value(for meter: EcologyMeter) -> Int {
        switch meter {
        case .oxygen: return oxygen
        case .water: return waterQuality
        case .comfort: return comfort
        }
    }
}

/// 生態引擎：把造景草稿換算成氧氣、水質、舒適度、平均分與星等，並提供教練建議。
///
/// 公式（三項皆夾在 0...100，門檻 70）：
/// - 氧氣   = 38 + 缸體緩衝(小 0／中 6／大 12) + 打氣石 24 + 過濾器 14 + 水草 10 + 清潔蝦 8 − 魚隻數 × 魚種耗氧
/// - 水質   = 42 + 缸體緩衝(小 0／中 4／大 8) + 過濾器 24 + 水草 12 + 清潔蝦 16 − 魚隻數 × 魚種污染
/// - 舒適度 = 水溫分(100 − |水溫 − 理想水溫| × 18) × 0.7 + 空間分 × 0.3 + 加熱棒 6 + 水草 4
///   空間分：使用率 ≤ 0.75 → 100；0.75–1.0 線性降到 70；> 1.0 再往下扣。
/// - 平均分 = 三項平均（四捨五入）
/// - 星等：三項都 ≥ 70 才開始給星；平均 ≥ 88 且使用率 ≤ 0.75 → 3★；平均 ≥ 78 → 2★；其餘 1★。
enum EcologyEngine {
    static let passThreshold = 70
    static let threeStarScore = 88
    static let threeStarMaxLoadRatio = 0.75
    static let twoStarScore = 78

    static let minTemperature = 18.0
    static let maxTemperature = 30.0
    static let temperatureStep = 0.5
    static let minBrightness = 20.0
    static let maxBrightness = 100.0
    static let brightnessStep = 10.0
    static let minFishCount = 1
    static let maxFishCount = 24

    static let aeratorOxygenBonus = 24
    static let filterOxygenBonus = 14
    static let plantsOxygenBonus = 10
    static let shrimpOxygenBonus = 8
    static let filterWaterBonus = 24
    static let plantsWaterBonus = 12
    static let shrimpWaterBonus = 16
    static let heaterComfortBonus = 6
    static let plantsComfortBonus = 4
    static let oxygenBase = 38.0
    static let waterBase = 42.0

    static let maxMaintenanceDays = 7
    static let maxTankNameLength = 14
    static let maxNoteLength = 100
    /// 創建魚缸日至少要在 1 小時之後。
    static let minLeadTime: TimeInterval = 60 * 60
    /// 最多預約 30 天內。
    static let maxLeadDays = 30
    static let maxLeadTime: TimeInterval = Double(maxLeadDays) * 24 * 60 * 60

    // MARK: - 夾值

    /// 水溫夾在 18...30 並對齊 0.5°C。
    static func clampedTemperature(_ value: Double) -> Double {
        let clamped = min(max(value, minTemperature), maxTemperature)
        return (clamped / temperatureStep).rounded() * temperatureStep
    }

    /// 亮度夾在 20...100 並對齊 10。
    static func clampedBrightness(_ value: Double) -> Double {
        let clamped = min(max(value, minBrightness), maxBrightness)
        return (clamped / brightnessStep).rounded() * brightnessStep
    }

    /// 魚隻數夾在 1...24。
    static func clampedFishCount(_ value: Int) -> Int {
        min(max(value, minFishCount), maxFishCount)
    }

    /// 這個缸最多能養幾尾這種魚（無條件捨去）。
    static func maxFishCount(tank: TankSize, species: FishSpecies) -> Int {
        Int((Double(tank.capacity) / species.spacePerFish).rounded(.down))
    }

    /// 空間使用率 = 魚隻數 × 每尾空間 ÷ 容量。
    static func loadRatio(tank: TankSize, species: FishSpecies, count: Int) -> Double {
        Double(max(count, 0)) * species.spacePerFish / Double(tank.capacity)
    }

    // MARK: - 健檢

    static func report(for draft: AquariumDraft) -> EcologyReport {
        report(
            tank: draft.tankSize,
            species: draft.species,
            fishCount: draft.fishCount,
            waterTemperature: draft.waterTemperature,
            aerator: draft.aerator,
            filter: draft.filter,
            livePlants: draft.livePlants,
            heater: draft.heater
        )
    }

    static func report(
        tank: TankSize,
        species: FishSpecies,
        fishCount: Int,
        waterTemperature: Double,
        aerator: Bool,
        filter: Bool,
        livePlants: Bool,
        heater: Bool
    ) -> EcologyReport {
        let count = clampedFishCount(fishCount)
        let ratio = loadRatio(tank: tank, species: species, count: count)
        let maxCount = maxFishCount(tank: tank, species: species)

        // 氧氣
        let oxygenSupply = oxygenBase
            + Double(tank.oxygenBuffer)
            + (aerator ? Double(aeratorOxygenBonus) : 0)
            + (filter ? Double(filterOxygenBonus) : 0)
            + (livePlants ? Double(plantsOxygenBonus) : 0)
            + (species.cleansWater ? Double(shrimpOxygenBonus) : 0)
        let oxygen = clampedScore(oxygenSupply - Double(count) * species.oxygenUse)

        // 水質
        let waterSupply = waterBase
            + Double(tank.waterBuffer)
            + (filter ? Double(filterWaterBonus) : 0)
            + (livePlants ? Double(plantsWaterBonus) : 0)
            + (species.cleansWater ? Double(shrimpWaterBonus) : 0)
        let waterQuality = clampedScore(waterSupply - Double(count) * species.wastePerFish)

        // 舒適度：水溫 70% + 空間 30%，再加設備加成
        let temperature = clampedTemperature(waterTemperature)
        let temperatureScore = max(0, 100 - abs(temperature - species.idealTemperature) * 18)
        let spaceScore: Double
        if ratio <= threeStarMaxLoadRatio {
            spaceScore = 100
        } else if ratio <= 1.0 {
            spaceScore = 100 - (ratio - threeStarMaxLoadRatio) / (1.0 - threeStarMaxLoadRatio) * 30
        } else {
            spaceScore = max(0, 70 - (ratio - 1.0) * 120)
        }
        let comfortValue = temperatureScore * 0.7
            + spaceScore * 0.3
            + (heater ? Double(heaterComfortBonus) : 0)
            + (livePlants ? Double(plantsComfortBonus) : 0)
        let comfort = clampedScore(comfortValue)

        let score = Int(((Double(oxygen) + Double(waterQuality) + Double(comfort)) / 3).rounded())
        let values: [EcologyMeter: Int] = [.oxygen: oxygen, .water: waterQuality, .comfort: comfort]
        let problems = EcologyMeter.allCases.filter { (values[$0] ?? 0) < passThreshold }

        let stars: Int
        if !problems.isEmpty {
            stars = 0
        } else if score >= threeStarScore && ratio <= threeStarMaxLoadRatio {
            stars = 3
        } else if score >= twoStarScore {
            stars = 2
        } else {
            stars = 1
        }

        return EcologyReport(
            oxygen: oxygen,
            waterQuality: waterQuality,
            comfort: comfort,
            score: score,
            stars: stars,
            loadRatio: ratio,
            capacity: tank.capacity,
            maxFishCount: maxCount,
            problems: problems
        )
    }

    private static func clampedScore(_ value: Double) -> Int {
        Int(min(max(value, 0), 100).rounded())
    }

    // MARK: - 文字

    /// 例如「26.0°C」。
    static func temperatureText(_ value: Double) -> String {
        String(format: "%.1f°C", value)
    }

    /// 例如「67%」。
    static func percentText(_ ratio: Double) -> String {
        "\(Int((ratio * 100).rounded()))%"
    }

    /// 「★★☆」。
    static func starText(_ stars: Int) -> String {
        let filled = min(max(stars, 0), 3)
        return String(repeating: "★", count: filled) + String(repeating: "☆", count: 3 - filled)
    }

    // MARK: - 教練建議

    /// 針對沒亮燈的指標，給出具體、可操作的建議。
    static func tips(for draft: AquariumDraft, report: EcologyReport) -> [String] {
        var tips: [String] = []
        let species = draft.species

        if report.problems.contains(.oxygen) {
            if !draft.aerator {
                tips.append("打開「打氣石」：氧氣 +\(aeratorOxygenBonus)，魚缸裡還會冒出氣泡")
            }
            if !draft.filter {
                tips.append("打開「過濾器」：氧氣 +\(filterOxygenBonus)")
            }
            if !draft.livePlants {
                tips.append("加入「水草」：氧氣 +\(plantsOxygenBonus)、水質 +\(plantsWaterBonus)")
            }
            if draft.fishCount > 1 {
                tips.append("減少魚隻：每少 1 尾\(species.title)可以少消耗 \(oxygenUseText(species.oxygenUse)) 氧氣")
            }
            if draft.tankSize != .large {
                tips.append("換成更大的魚缸：缸體緩衝更高，氧氣基本分 +6～12")
            }
        }

        if report.problems.contains(.water) {
            if !draft.filter {
                tips.append("打開「過濾器」：水質 +\(filterWaterBonus)")
            }
            if !draft.livePlants {
                tips.append("加入「水草」：水質 +\(plantsWaterBonus)")
            }
            if !species.cleansWater {
                tips.append("換成清潔蝦：自帶水質 +\(shrimpWaterBonus)，或減少魚隻")
            } else if draft.fishCount > 1 {
                tips.append("減少魚隻：每少 1 尾清潔蝦可以少 \(wasteText(species.wastePerFish)) 的水質負擔")
            }
            if draft.tankSize != .large {
                tips.append("換成更大的魚缸：水質緩衝 +4～8")
            }
        }

        if report.problems.contains(.comfort) {
            let temperature = clampedTemperature(draft.waterTemperature)
            if abs(temperature - species.idealTemperature) > 0.75 {
                tips.append("把水溫調到 \(temperatureText(species.idealTemperature))：這是\(species.title)最舒服的溫度")
            }
            if report.loadRatio > threeStarMaxLoadRatio {
                tips.append("留點活動空間：減少魚隻或換大缸，讓空間使用率降到 75% 以下")
            }
            if !draft.heater {
                tips.append("打開「加熱棒」：舒適度 +\(heaterComfortBonus)")
            }
            if !draft.livePlants {
                tips.append("加入「水草」：舒適度 +\(plantsComfortBonus)")
            }
        }

        return tips
    }

    /// 已經平衡、但還沒拿到三星時，還差什麼。
    static func threeStarTips(for report: EcologyReport) -> [String] {
        guard report.isBalanced, report.stars < 3 else { return [] }
        var tips: [String] = []
        if report.loadRatio > threeStarMaxLoadRatio {
            tips.append("把空間使用率降到 75% 以下（少養幾隻或換大缸），目前 \(percentText(report.loadRatio))")
        }
        if report.score < threeStarScore {
            tips.append("把生態評分拉到 \(threeStarScore) 以上（微調水溫、減少魚隻），目前 \(report.score) 分")
        }
        return tips
    }

    private static func oxygenUseText(_ value: Double) -> String {
        value == value.rounded() ? String(format: "%.0f", value) : String(format: "%.2f", value)
    }

    private static func wasteText(_ value: Double) -> String {
        value == value.rounded() ? String(format: "%.0f", value) : String(format: "%.2f", value)
    }
}
