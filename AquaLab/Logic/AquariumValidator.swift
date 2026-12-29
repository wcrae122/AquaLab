import Foundation

/// 創建魚缸前可能遇到的問題，每一種都對應一個提醒 alert。
enum AquariumIssue: Equatable {
    case missingName
    case nameTooLong
    case noFish
    case overstocked(maxCount: Int)
    case unbalanced([EcologyMeter])
    case setupTooSoon
    case setupTooFar
    case maintenanceTooFar
    case noteTooLong

    var title: String {
        switch self {
        case .missingName: return "還差一個魚缸名字"
        case .nameTooLong: return "魚缸名稱有點長"
        case .noFish: return "魚缸裡還沒有魚"
        case .overstocked: return "魚太多了！"
        case .unbalanced: return "魚缸還沒準備好"
        case .setupTooSoon: return "創建魚缸時間太近了"
        case .setupTooFar: return "創建魚缸日太遠了"
        case .maintenanceTooFar: return "保養日太遠了"
        case .noteTooLong: return "備註太長了"
        }
    }
}

/// 創建魚缸驗證：名稱、魚隻數量與容量、生態平衡、創建魚缸日、換水日、備註長度。
enum AquariumValidator {
    /// 回傳第一個發現的問題；nil 代表可以創建魚缸。
    static func validate(_ draft: AquariumDraft, now: Date = Date(), calendar: Calendar = .current) -> AquariumIssue? {
        let name = draft.trimmedName
        if name.isEmpty {
            return .missingName
        }
        if name.count > EcologyEngine.maxTankNameLength {
            return .nameTooLong
        }
        if draft.fishCount < EcologyEngine.minFishCount {
            return .noFish
        }

        let report = EcologyEngine.report(for: draft)
        if draft.fishCount > report.maxFishCount {
            return .overstocked(maxCount: report.maxFishCount)
        }
        if !report.isBalanced {
            return .unbalanced(report.problems)
        }

        if draft.setupDate < now.addingTimeInterval(EcologyEngine.minLeadTime) {
            return .setupTooSoon
        }
        if draft.setupDate > now.addingTimeInterval(EcologyEngine.maxLeadTime) {
            return .setupTooFar
        }
        if let lastMaintenance = draft.sortedMaintenanceDates.last,
           lastMaintenance > now.addingTimeInterval(EcologyEngine.maxLeadTime) {
            return .maintenanceTooFar
        }
        if draft.trimmedNote.count > EcologyEngine.maxNoteLength {
            return .noteTooLong
        }
        return nil
    }

    /// 把問題組合成 alert 內文（含健檢數字與教練建議）。
    static func message(for issue: AquariumIssue, draft: AquariumDraft, report: EcologyReport? = nil, now: Date = Date(), calendar: Calendar = .current) -> String {
        let report = report ?? EcologyEngine.report(for: draft)
        switch issue {
        case .missingName:
            return "幫魚缸取個名字吧！它會顯示在魚缸健檢、分享文字和「我的水族館」裡。"
        case .nameTooLong:
            return "魚缸名稱最多 \(EcologyEngine.maxTankNameLength) 個字，請幫我們縮短一點。"
        case .noFish:
            return "魚缸裡至少要有 \(EcologyEngine.minFishCount) 尾魚，用 Stepper 加幾尾吧。"
        case .overstocked(let maxCount):
            let count = draft.fishCount
            let space = spaceText(draft.species.spacePerFish)
            return "\(draft.tankSize.title)的空間是 \(draft.tankSize.capacity) 單位，每尾\(draft.species.title)需要 \(space) 單位，最多只能養 \(maxCount) 尾。\n目前有 \(count) 尾，請減少 \(count - maxCount) 尾，或換成更大的魚缸。"
        case .unbalanced(let problems):
            let values = problems.map { "\($0.title) \(report.value(for: $0))" }.joined(separator: "、")
            var lines: [String] = []
            lines.append("\(values) 還沒達到 \(EcologyEngine.passThreshold) 分的平衡線。")
            let tips = EcologyEngine.tips(for: draft, report: report)
            if !tips.isEmpty {
                lines.append("")
                lines.append("教練建議：")
                lines.append(contentsOf: tips.map { "・\($0)" })
            }
            return lines.joined(separator: "\n")
        case .setupTooSoon:
            return "創建魚缸日至少要在 \(Int(EcologyEngine.minLeadTime / 3_600)) 小時之後，讓水質先穩定下來。"
        case .setupTooFar:
            return "最多只能預約 \(EcologyEngine.maxLeadDays) 天內創建魚缸。"
        case .maintenanceTooFar:
            return "換水／保養日最多只能安排在 \(EcologyEngine.maxLeadDays) 天內。"
        case .noteTooLong:
            return "照顧備註最多 \(EcologyEngine.maxNoteLength) 個字，請幫我們精簡一下。"
        }
    }

    private static func spaceText(_ value: Double) -> String {
        value == value.rounded() ? String(format: "%.0f", value) : String(format: "%.1f", value)
    }
}
