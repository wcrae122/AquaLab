import Foundation

/// 水族館會用到的顏色（0...1 的 sRGB 分量）。不依賴 SwiftUI，方便單元測試與 Canvas 共用。
struct TankTint: Hashable, Codable {
    var red: Double
    var green: Double
    var blue: Double

    /// 預設 LED 色：水藍。
    static let aqua = TankTint(red: 0.24, green: 0.86, blue: 0.78)
    static let coral = TankTint(red: 1.0, green: 0.54, blue: 0.40)
    static let gold = TankTint(red: 1.0, green: 0.82, blue: 0.40)
    static let violet = TankTint(red: 0.60, green: 0.55, blue: 1.0)
    static let pink = TankTint(red: 1.0, green: 0.45, blue: 0.68)
    static let mint = TankTint(red: 0.45, green: 0.92, blue: 0.66)

    /// 隨機造景時可以骰到的 LED 顏色。
    static let ledPalette: [TankTint] = [.aqua, .coral, .gold, .violet, .pink, .mint]

    func mixed(with other: TankTint, amount: Double) -> TankTint {
        let t = min(max(amount, 0), 1)
        return TankTint(
            red: red + (other.red - red) * t,
            green: green + (other.green - green) * t,
            blue: blue + (other.blue - blue) * t
        )
    }

    func lightened(_ amount: Double) -> TankTint {
        mixed(with: TankTint(red: 1, green: 1, blue: 1), amount: amount)
    }

    func darkened(_ amount: Double) -> TankTint {
        mixed(with: TankTint(red: 0, green: 0, blue: 0), amount: amount)
    }
}

/// 魚缸尺寸：容量（空間單位）與水體緩衝都不同。
enum TankSize: String, CaseIterable, Identifiable, Codable {
    case small
    case medium
    case large

    var id: String { rawValue }

    var title: String {
        switch self {
        case .small: return "小型缸"
        case .medium: return "中型缸"
        case .large: return "大型缸"
        }
    }

    var shortTitle: String {
        switch self {
        case .small: return "小缸"
        case .medium: return "中缸"
        case .large: return "大缸"
        }
    }

    /// 容量（空間單位）。孔雀魚每尾佔 1 單位，所以小／中／大缸最多 6／12／24 尾孔雀魚。
    var capacity: Int {
        switch self {
        case .small: return 6
        case .medium: return 12
        case .large: return 24
        }
    }

    /// 缸體緩衝：水體愈大，氧氣與水質的基本分愈高。
    var oxygenBuffer: Int {
        switch self {
        case .small: return 0
        case .medium: return 6
        case .large: return 12
        }
    }

    var waterBuffer: Int {
        switch self {
        case .small: return 0
        case .medium: return 4
        case .large: return 8
        }
    }

    /// 魚缸預覽時玻璃缸內縮的比例（小缸畫得小一點）。
    var glassInset: Double {
        switch self {
        case .small: return 30
        case .medium: return 20
        case .large: return 10
        }
    }
}

/// 可以養的魚種（含清潔蝦）：每種都有自己的空間、耗氧、污染與理想水溫。
enum FishSpecies: String, CaseIterable, Identifiable, Codable {
    case guppy
    case neon
    case goldfish
    case clownfish
    case shrimp

    var id: String { rawValue }

    var title: String {
        switch self {
        case .guppy: return "孔雀魚"
        case .neon: return "日光燈"
        case .goldfish: return "金魚"
        case .clownfish: return "小丑魚"
        case .shrimp: return "清潔蝦"
        }
    }

    var tagline: String {
        switch self {
        case .guppy: return "溫和好養，入門首選"
        case .neon: return "群游時像水裡的一道光"
        case .goldfish: return "優雅但吃多拉多，需要大空間"
        case .clownfish: return "喜歡溫暖的水，小丑魚的活力十足"
        case .shrimp: return "清潔小幫手，會幫忙顧水質"
        }
    }

    /// 每尾佔用的空間單位。
    var spacePerFish: Double {
        switch self {
        case .guppy: return 1.0
        case .neon: return 1.0
        case .goldfish: return 2.0
        case .clownfish: return 1.5
        case .shrimp: return 0.5
        }
    }

    /// 每尾消耗的氧氣。
    var oxygenUse: Double {
        switch self {
        case .guppy: return 1.0
        case .neon: return 1.25
        case .goldfish: return 2.0
        case .clownfish: return 1.5
        case .shrimp: return 0.5
        }
    }

    /// 每尾造成的水質負擔。
    var wastePerFish: Double {
        switch self {
        case .guppy: return 0.6
        case .neon: return 0.6
        case .goldfish: return 1.25
        case .clownfish: return 1.0
        case .shrimp: return 0.25
        }
    }

    /// 最舒服的水溫（°C）。
    var idealTemperature: Double {
        switch self {
        case .guppy: return 26.0
        case .neon: return 25.0
        case .goldfish: return 20.0
        case .clownfish: return 26.5
        case .shrimp: return 25.5
        }
    }

    /// 清潔蝦自帶水質 +16、氧氣 +8。
    var cleansWater: Bool { self == .shrimp }

    // MARK: 繪製用色票

    var bodyTint: TankTint {
        switch self {
        case .guppy: return TankTint(red: 1.0, green: 0.56, blue: 0.42)
        case .neon: return TankTint(red: 0.28, green: 0.70, blue: 0.95)
        case .goldfish: return TankTint(red: 1.0, green: 0.68, blue: 0.28)
        case .clownfish: return TankTint(red: 1.0, green: 0.52, blue: 0.28)
        case .shrimp: return TankTint(red: 1.0, green: 0.58, blue: 0.70)
        }
    }

    var shadeTint: TankTint {
        switch self {
        case .guppy: return TankTint(red: 0.90, green: 0.36, blue: 0.24)
        case .neon: return TankTint(red: 0.12, green: 0.40, blue: 0.80)
        case .goldfish: return TankTint(red: 0.94, green: 0.42, blue: 0.14)
        case .clownfish: return TankTint(red: 0.92, green: 0.34, blue: 0.12)
        case .shrimp: return TankTint(red: 0.86, green: 0.34, blue: 0.50)
        }
    }

    var accentTint: TankTint {
        switch self {
        case .guppy: return TankTint(red: 0.12, green: 0.42, blue: 0.50)
        case .neon: return TankTint(red: 0.78, green: 0.98, blue: 1.0)
        case .goldfish: return TankTint(red: 1.0, green: 0.88, blue: 0.64)
        case .clownfish: return TankTint(red: 1.0, green: 0.97, blue: 0.92)
        case .shrimp: return TankTint(red: 1.0, green: 0.88, blue: 0.92)
        }
    }

    var tailTint: TankTint {
        switch self {
        case .guppy: return TankTint(red: 0.25, green: 0.86, blue: 0.80)
        case .neon: return TankTint(red: 0.55, green: 0.86, blue: 1.0)
        case .goldfish: return TankTint(red: 1.0, green: 0.80, blue: 0.52)
        case .clownfish: return TankTint(red: 1.0, green: 0.72, blue: 0.46)
        case .shrimp: return TankTint(red: 1.0, green: 0.70, blue: 0.80)
        }
    }

    /// 魚在魚缸裡的相對大小（孔雀魚 1.0 為基準，繪製時再換算）。
    var drawScale: Double {
        switch self {
        case .guppy: return 0.86
        case .neon: return 0.72
        case .goldfish: return 1.12
        case .clownfish: return 1.0
        case .shrimp: return 0.68
        }
    }
}

/// 造景主題：改變底砂、石組／沉船／珊瑚與水草的顏色。
enum AquariumTheme: String, CaseIterable, Identifiable, Codable {
    case meadow
    case zen
    case wreck
    case neon

    var id: String { rawValue }

    var title: String {
        switch self {
        case .meadow: return "自然草原"
        case .zen: return "日式枯山水"
        case .wreck: return "沉船秘境"
        case .neon: return "霓虹礁岩"
        }
    }

    var tagline: String {
        switch self {
        case .meadow: return "綠草、鵝卵石與明亮的水草缸"
        case .zen: return "白沙波紋、沉穩石組與極簡水草"
        case .wreck: return "沉船殘骸與深色底砂的探險感"
        case .neon: return "火山岩、發光珊瑚與夜店般的燈光"
        }
    }

    var sandTint: TankTint {
        switch self {
        case .meadow: return TankTint(red: 0.93, green: 0.86, blue: 0.68)
        case .zen: return TankTint(red: 0.88, green: 0.85, blue: 0.78)
        case .wreck: return TankTint(red: 0.72, green: 0.58, blue: 0.42)
        case .neon: return TankTint(red: 0.30, green: 0.30, blue: 0.46)
        }
    }

    var plantTint: TankTint {
        switch self {
        case .meadow: return TankTint(red: 0.33, green: 0.76, blue: 0.50)
        case .zen: return TankTint(red: 0.52, green: 0.68, blue: 0.40)
        case .wreck: return TankTint(red: 0.20, green: 0.62, blue: 0.46)
        case .neon: return TankTint(red: 0.58, green: 0.48, blue: 0.96)
        }
    }

    var rockTint: TankTint {
        switch self {
        case .meadow: return TankTint(red: 0.46, green: 0.54, blue: 0.52)
        case .zen: return TankTint(red: 0.32, green: 0.34, blue: 0.38)
        case .wreck: return TankTint(red: 0.30, green: 0.22, blue: 0.20)
        case .neon: return TankTint(red: 0.16, green: 0.16, blue: 0.28)
        }
    }
}

/// 造景時正在編輯的魚缸草稿，所有輸入元件的值都集中在這裡。
struct AquariumDraft: Equatable, Codable {
    var tankName: String
    var tankSize: TankSize
    var species: FishSpecies
    var fishCount: Int
    var theme: AquariumTheme
    /// 水溫 18...30°C，每格 0.5。
    var waterTemperature: Double
    /// LED 燈光亮度 20...100，每格 10。
    var lightBrightness: Double
    /// LED 燈光顏色（ColorPicker）。
    var ledTint: TankTint
    /// 打氣石：氧氣 +24，魚缸會冒氣泡。
    var aerator: Bool
    /// 過濾器：水質 +24、氧氣 +14。
    var filter: Bool
    /// 水草：氧氣 +10、水質 +12、舒適度 +4，魚缸裡會搖擺。
    var livePlants: Bool
    /// 加熱棒：舒適度 +6。
    var heater: Bool
    /// 創建魚缸日與時間。
    var setupDate: Date
    /// 換水／保養日（每天 00:00、由小到大）；空陣列 = 尚未安排。
    var maintenanceDates: [Date]
    var note: String
    /// 背景照片（PhotosPicker 選到、已縮成 256 px 的小圖）。
    var backdropPhotoData: Data?

    init(
        tankName: String = "",
        tankSize: TankSize = .medium,
        species: FishSpecies = .guppy,
        fishCount: Int = 8,
        theme: AquariumTheme = .meadow,
        waterTemperature: Double = 26.0,
        lightBrightness: Double = 80,
        ledTint: TankTint = .aqua,
        aerator: Bool = true,
        filter: Bool = true,
        livePlants: Bool = true,
        heater: Bool = false,
        setupDate: Date = Date().addingTimeInterval(2 * 60 * 60),
        maintenanceDates: [Date] = [],
        note: String = "",
        backdropPhotoData: Data? = nil
    ) {
        self.tankName = tankName
        self.tankSize = tankSize
        self.species = species
        self.fishCount = fishCount
        self.theme = theme
        self.waterTemperature = waterTemperature
        self.lightBrightness = lightBrightness
        self.ledTint = ledTint
        self.aerator = aerator
        self.filter = filter
        self.livePlants = livePlants
        self.heater = heater
        self.setupDate = setupDate
        self.maintenanceDates = maintenanceDates
        self.note = note
        self.backdropPhotoData = backdropPhotoData
    }

    var trimmedName: String { tankName.trimmingCharacters(in: .whitespacesAndNewlines) }
    var trimmedNote: String { note.trimmingCharacters(in: .whitespacesAndNewlines) }

    var sortedMaintenanceDates: [Date] { maintenanceDates.sorted() }
    var hasPhotoBackdrop: Bool { backdropPhotoData != nil }

    /// 例如「打氣石、過濾器、水草」；沒有開任何設備時回傳「無」。
    var equipmentText: String {
        var items: [String] = []
        if aerator { items.append("打氣石") }
        if filter { items.append("過濾器") }
        if livePlants { items.append("水草") }
        if heater { items.append("加熱棒") }
        return items.isEmpty ? "無" : items.joined(separator: "、")
    }

    /// 這個缸最多能養幾尾目前選的魚種。
    var maxFishCount: Int { EcologyEngine.maxFishCount(tank: tankSize, species: species) }

    /// 空間使用率（魚隻數 × 每尾空間 ÷ 容量），可能大於 1（超量）。
    var loadRatio: Double { EcologyEngine.loadRatio(tank: tankSize, species: species, count: fishCount) }
}

/// 已創建魚缸的魚缸紀錄，會持久化在 UserDefaults，並顯示在「我的水族館」。
struct AquariumRecord: Identifiable, Codable, Equatable {
    let id: UUID
    let createdAt: Date
    let tankName: String
    let tankSize: TankSize
    let species: FishSpecies
    let fishCount: Int
    let theme: AquariumTheme
    let waterTemperature: Double
    let lightBrightness: Double
    let ledTint: TankTint
    let aerator: Bool
    let filter: Bool
    let livePlants: Bool
    let heater: Bool
    let setupDate: Date
    let maintenanceDates: [Date]
    let note: String
    let backdropPhotoData: Data?
    /// 創建魚缸當下的健檢結果（0–100）。
    let oxygen: Int
    let waterQuality: Int
    let comfort: Int
    let score: Int
    let stars: Int

    init(id: UUID = UUID(), draft: AquariumDraft, report: EcologyReport, createdAt: Date = Date()) {
        self.id = id
        self.createdAt = createdAt
        self.tankName = draft.trimmedName
        self.tankSize = draft.tankSize
        self.species = draft.species
        self.fishCount = draft.fishCount
        self.theme = draft.theme
        self.waterTemperature = draft.waterTemperature
        self.lightBrightness = draft.lightBrightness
        self.ledTint = draft.ledTint
        self.aerator = draft.aerator
        self.filter = draft.filter
        self.livePlants = draft.livePlants
        self.heater = draft.heater
        self.setupDate = draft.setupDate
        self.maintenanceDates = draft.sortedMaintenanceDates
        self.note = draft.trimmedNote
        self.backdropPhotoData = draft.backdropPhotoData
        self.oxygen = report.oxygen
        self.waterQuality = report.waterQuality
        self.comfort = report.comfort
        self.score = report.score
        self.stars = report.stars
    }

    /// 魚缸縮圖與「我的水族館」預覽用的設定。
    var tankConfiguration: TankConfiguration {
        TankConfiguration(
            tankSize: tankSize,
            species: species,
            fishCount: fishCount,
            theme: theme,
            waterTemperature: waterTemperature,
            lightBrightness: lightBrightness,
            ledTint: ledTint,
            aerator: aerator,
            filter: filter,
            livePlants: livePlants,
            heater: heater,
            backdropPhotoData: backdropPhotoData
        )
    }

    /// 例如「孔雀魚 × 8」。
    var residentsText: String { "\(species.title) × \(fishCount)" }

    /// 例如「中型缸・自然草原」。
    var layoutText: String { "\(tankSize.title)・\(theme.title)" }

    /// 空間使用率（0...1 以上）。
    var loadRatio: Double { EcologyEngine.loadRatio(tank: tankSize, species: species, count: fishCount) }

    var equipmentText: String {
        var items: [String] = []
        if aerator { items.append("打氣石") }
        if filter { items.append("過濾器") }
        if livePlants { items.append("水草") }
        if heater { items.append("加熱棒") }
        return items.isEmpty ? "無" : items.joined(separator: "、")
    }
}
