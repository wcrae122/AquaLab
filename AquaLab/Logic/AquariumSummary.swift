import Foundation

/// 把造景草稿組成各種給人看的文字：日期、換水行程、分享文字、確認與成功訊息。
enum AquariumSummary {
    /// 24 小時制的「HH:mm」。
    static func timeText(for date: Date, calendar: Calendar = .current) -> String {
        String(format: "%02d:%02d", calendar.component(.hour, from: date), calendar.component(.minute, from: date))
    }

    /// 「12月30日」。
    static func dayText(for date: Date, calendar: Calendar = .current) -> String {
        "\(calendar.component(.month, from: date))月\(calendar.component(.day, from: date))日"
    }

    /// 「今天 15:30」「明天 10:00」「12月30日 15:30」。
    static func dateTimeText(for date: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
        let time = timeText(for: date, calendar: calendar)
        if calendar.isDate(date, inSameDayAs: now) {
            return "今天 \(time)"
        }
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: now),
           calendar.isDate(date, inSameDayAs: tomorrow) {
            return "明天 \(time)"
        }
        return "\(dayText(for: date, calendar: calendar)) \(time)"
    }

    /// 換水／保養日清單：「尚未安排」「12月31日、1月2日（共 2 天）」；超過 4 天只列第一天。
    static func maintenanceText(for draft: AquariumDraft, calendar: Calendar = .current) -> String {
        maintenanceText(for: draft.sortedMaintenanceDates, calendar: calendar)
    }

    static func maintenanceText(for dates: [Date], calendar: Calendar = .current) -> String {
        let sorted = dates.sorted()
        guard !sorted.isEmpty else { return "尚未安排" }
        if sorted.count <= 4 {
            let list = sorted.map { dayText(for: $0, calendar: calendar) }.joined(separator: "、")
            return "\(list)（共 \(sorted.count) 天）"
        }
        return "\(dayText(for: sorted[0], calendar: calendar)) 起 \(sorted.count) 天"
    }

    /// 三項指標的摘要，例如「氧氣 84・水質 77・舒適度 100」。
    static func metersText(for report: EcologyReport) -> String {
        "氧氣 \(report.oxygen)・水質 \(report.waterQuality)・舒適度 \(report.comfort)"
    }

    /// 「87 分（★★☆）」。
    static func scoreText(for report: EcologyReport) -> String {
        "\(report.score) 分（\(EcologyEngine.starText(report.stars))）"
    }

    /// 完整、可貼到聊天室的造景清單（contextMenu 的「複製造景清單」會用）。
    static func scapeText(for draft: AquariumDraft, report: EcologyReport, now: Date = Date(), calendar: Calendar = .current) -> String {
        var lines: [String] = []
        lines.append("【AquaLab 水族造景實驗室】")
        lines.append("🐠 魚缸：\(draft.trimmedName)")
        lines.append("尺寸：\(draft.tankSize.title)（\(draft.tankSize.capacity) 空間單位）｜主題：\(draft.theme.title)")
        lines.append("魚種：\(draft.species.title) × \(draft.fishCount)（空間使用 \(EcologyEngine.percentText(report.loadRatio))）")
        lines.append("環境：水溫 \(EcologyEngine.temperatureText(draft.waterTemperature))・LED 亮度 \(Int(draft.lightBrightness))%・\(draft.equipmentText)")
        lines.append("創建魚缸日：\(dateTimeText(for: draft.setupDate, now: now, calendar: calendar))")
        lines.append("換水／保養日：\(maintenanceText(for: draft, calendar: calendar))")
        lines.append("背景照片：\(draft.hasPhotoBackdrop ? "有" : "無")")
        if !draft.trimmedNote.isEmpty {
            lines.append("備註：\(draft.trimmedNote)")
        }
        lines.append("生態評分：\(scoreText(for: report))")
        lines.append(metersText(for: report))
        return lines.joined(separator: "\n")
    }

    /// 創建魚缸前確認 alert 的內容。
    static func confirmationMessage(for draft: AquariumDraft, report: EcologyReport, now: Date = Date(), calendar: Calendar = .current) -> String {
        var lines: [String] = []
        lines.append("🐠 \(draft.trimmedName)")
        lines.append("\(draft.tankSize.title)・\(draft.theme.title)・\(draft.species.title) × \(draft.fishCount)")
        lines.append("空間使用：\(EcologyEngine.percentText(report.loadRatio))（上限 \(report.maxFishCount) 尾）")
        lines.append("創建魚缸日：\(dateTimeText(for: draft.setupDate, now: now, calendar: calendar))")
        lines.append("換水／保養日：\(maintenanceText(for: draft, calendar: calendar))")
        lines.append("生態評分：\(scoreText(for: report))")
        lines.append(metersText(for: report))
        return lines.joined(separator: "\n")
    }

    /// 創建魚缸成功 alert 的內容（tanks 是含這座魚缸的累計創建魚缸數）。
    static func successMessage(for record: AquariumRecord, tanks: Int, now: Date = Date(), calendar: Calendar = .current) -> String {
        var lines: [String] = []
        lines.append("「\(record.tankName)」創建魚缸成功！🎉")
        lines.append("\(record.layoutText)・\(record.residentsText)")
        lines.append("創建魚缸日：\(dateTimeText(for: record.setupDate, now: now, calendar: calendar))")
        lines.append("換水／保養日：\(maintenanceText(for: record.maintenanceDates, calendar: calendar))")
        lines.append("生態評分：\(record.score) 分（\(EcologyEngine.starText(record.stars))）")
        lines.append("氧氣 \(record.oxygen)・水質 \(record.waterQuality)・舒適度 \(record.comfort)")
        lines.append("我的水族館：+1 座（累計 \(tanks) 座）")
        return lines.joined(separator: "\n")
    }
}
