import Foundation

/// 隨機造景：骰出魚缸尺寸、魚種、造景主題、魚隻數、水溫、LED 亮度與顏色，
/// 並自動開好打氣石、過濾器與水草，保證骰出來的魚缸一定通過生態平衡、可以直接創建魚缸。
/// 保留魚缸名稱、創建魚缸日、換水日、備註與背景照片。
enum ScapeRandomizer {
    static func randomize(_ draft: AquariumDraft, using generator: inout some RandomNumberGenerator) -> AquariumDraft {
        var result = draft

        let tank = TankSize.allCases.randomElement(using: &generator) ?? .medium
        let species = FishSpecies.allCases.randomElement(using: &generator) ?? .guppy
        result.tankSize = tank
        result.species = species
        result.theme = AquariumTheme.allCases.randomElement(using: &generator) ?? .meadow

        // 魚隻數抓容量上限的 30%～85%（至少 1 尾、最多 24 尾），留一點空間比較好拿星。
        let maxCount = min(EcologyEngine.maxFishCount(tank: tank, species: species), EcologyEngine.maxFishCount)
        let lower = max(1, Int((Double(maxCount) * 0.3).rounded()))
        let upper = max(lower, Int((Double(maxCount) * 0.85).rounded(.down)))
        result.fishCount = Int.random(in: lower...upper, using: &generator)

        // 基本設備全開、水溫貼近魚種理想值，確保三條指標都過關。
        result.aerator = true
        result.filter = true
        result.livePlants = true
        result.heater = Bool.random(using: &generator)

        let offsets: [Double] = [0, -0.5, 0.5]
        let offset = offsets.randomElement(using: &generator) ?? 0
        result.waterTemperature = EcologyEngine.clampedTemperature(species.idealTemperature + offset)

        result.lightBrightness = Double(Int.random(in: 5...10, using: &generator)) * EcologyEngine.brightnessStep
        result.ledTint = TankTint.ledPalette.randomElement(using: &generator) ?? .aqua

        return result
    }

    static func randomize(_ draft: AquariumDraft) -> AquariumDraft {
        var generator = SystemRandomNumberGenerator()
        return randomize(draft, using: &generator)
    }
}
