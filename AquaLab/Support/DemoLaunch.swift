import Foundation
import UIKit

/// 展示 / 截圖用的啟動參數（只在 DEBUG 的截圖流程使用；不帶參數時完全不會生效）。
///
/// 例如：
/// - `-demoTab 1`：直接開到「UIKit 快速創建魚缸」分頁
/// - `-demoPreset zen -demoScroll health`：套用範例魚缸並捲到魚缸健檢
/// - `-demoAlert confirm`：自動跳出確認 alert
/// - `-demoSeedHistory -demoHistory`：塞入範例紀錄並打開「我的水族館」
struct DemoLaunch {
    var tab: Int?
    var preset: String?
    var scroll: String?
    var alert: String?
    var history: Bool
    var seedHistory: Bool
    var checklist: Bool

    static let current: DemoLaunch = {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        func value(after key: String) -> String? {
            guard let index = args.firstIndex(of: key), args.indices.contains(index + 1) else { return nil }
            return args[index + 1]
        }
        return DemoLaunch(
            tab: value(after: "-demoTab").flatMap(Int.init),
            preset: value(after: "-demoPreset"),
            scroll: value(after: "-demoScroll"),
            alert: value(after: "-demoAlert"),
            history: args.contains("-demoHistory"),
            seedHistory: args.contains("-demoSeedHistory"),
            checklist: args.contains("-demoChecklist")
        )
        #else
        return DemoLaunch(tab: nil, preset: nil, scroll: nil, alert: nil, history: false, seedHistory: false, checklist: false)
        #endif
    }()

    /// 範例魚缸草稿。
    static func preset(named name: String, now: Date = Date()) -> AquariumDraft? {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        func day(_ offset: Int) -> Date {
            calendar.date(byAdding: .day, value: offset, to: today) ?? today
        }
        let backdrop = UIImage(named: "BackdropArt")?.pngData().flatMap(PhotoSticker.prepare)

        switch name {
        case "reef":
            // 預設範例：中型缸、孔雀魚 8 尾、自然草原；可以創建魚缸但只有 2★（少養兩隻就能拿三星）。
            return AquariumDraft(
                tankName: "小藍的家",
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
                setupDate: now.addingTimeInterval(2 * 60 * 60 + 30 * 60),
                maintenanceDates: [day(2), day(5)],
                note: "三天換一次水，飼料一天兩次！"
            )
        case "zen":
            // 三星範例：大型缸、金魚 3 尾、日式枯山水、20°C、加背景照片。
            return AquariumDraft(
                tankName: "枯山水・靜",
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
                setupDate: now.addingTimeInterval(3 * 60 * 60 + 15 * 60),
                maintenanceDates: [day(3), day(7)],
                note: "金魚怕熱，水溫維持 20°C 左右。",
                backdropPhotoData: backdrop
            )
        case "neon":
            // 霓虹範例：中型缸、小丑魚 6 尾、霓虹礁岩、加熱棒與粉紅 LED。
            return AquariumDraft(
                tankName: "霓虹礁岩",
                tankSize: .medium,
                species: .clownfish,
                fishCount: 6,
                theme: .neon,
                waterTemperature: 26.5,
                lightBrightness: 100,
                ledTint: TankTint(red: 1.0, green: 0.42, blue: 0.72),
                aerator: true,
                filter: true,
                livePlants: true,
                heater: true,
                setupDate: now.addingTimeInterval(4 * 60 * 60 + 10 * 60),
                maintenanceDates: [day(1), day(4), day(8)],
                note: "小丑魚喜歡 26.5°C，晚上開霓虹燈！",
                backdropPhotoData: backdrop
            )
        default:
            return nil
        }
    }

    /// 範例水族館紀錄（三座）。換水日改成「從今天算起」的未來日期，看起來才像真的照顧行程。
    static func sampleRecords(now: Date = Date()) -> [AquariumRecord] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        func day(_ offset: Int) -> Date {
            calendar.date(byAdding: .day, value: offset, to: today) ?? today
        }
        let schedules: [String: [Date]] = [
            "reef": [day(2), day(5)],
            "zen": [day(3), day(7)],
            "neon": [day(1), day(4), day(8)],
        ]
        func record(named name: String, createdAt: Date) -> AquariumRecord? {
            guard var draft = preset(named: name, now: createdAt) else { return nil }
            if let dates = schedules[name] {
                draft.maintenanceDates = dates
            }
            return AquariumRecord(draft: draft, report: EcologyEngine.report(for: draft), createdAt: createdAt)
        }
        return [
            record(named: "reef", createdAt: now.addingTimeInterval(-2 * 3_600)),
            record(named: "zen", createdAt: now.addingTimeInterval(-26 * 3_600)),
            record(named: "neon", createdAt: now.addingTimeInterval(-50 * 3_600)),
        ].compactMap { $0 }
    }
}
