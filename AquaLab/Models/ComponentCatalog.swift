import Foundation

/// 「元件一覽」清單中的一列：元件名稱與本 App 的使用位置。
struct ComponentItem: Identifiable, Hashable {
    let id: String
    let name: String
    let usage: String
}

/// 對照題目列出的 SwiftUI / UIKit 輸入元件，記錄每個元件在 AquaLab 裡實際派上用場的地方。
enum ComponentCatalog {
    /// 題目列出的 SwiftUI 輸入元件數量（TextField、Slider、Toggle、Picker、DatePicker、MultiDatePicker、
    /// Stepper、TextEditor、contextMenu、alert、PhotoPicker、ColorPicker）。
    static let swiftUIRequiredCount = 12
    /// 題目列出的 UIKit 輸入元件數量（UIButton、UITextField、UISlider、UISwitch、UISegmentedControl、
    /// UIDatePicker、UITextView、UIStepper、UIAlertController、Pull Down Button、Pop Up Button）。
    static let uiKitRequiredCount = 11

    static let swiftUI: [ComponentItem] = [
        ComponentItem(
            id: "swiftui.textfield",
            name: "TextField",
            usage: "「魚缸名稱」輸入（最多 14 個字），會顯示在魚缸健檢、分享文字與「我的水族館」。"
        ),
        ComponentItem(
            id: "swiftui.slider",
            name: "Slider",
            usage: "水溫 18–30°C（每格 0.5°C）與 LED 燈光亮度 20–100%（每格 10%）：水溫影響舒適度，亮度讓魚缸忽明忽暗。"
        ),
        ComponentItem(
            id: "swiftui.toggle",
            name: "Toggle（Switch）",
            usage: "打氣石（氧氣 +24、冒氣泡）、過濾器（水質 +24）、水草（氧氣 +10／水質 +12、會搖擺）、加熱棒（舒適度 +6）。"
        ),
        ComponentItem(
            id: "swiftui.picker",
            name: "Picker",
            usage: "魚缸尺寸（segmented：小型缸／中型缸／大型缸）、魚種（menu：5 種）、造景主題（menu：4 種，會改變底砂、石組與水草）。"
        ),
        ComponentItem(
            id: "swiftui.datepicker",
            name: "DatePicker",
            usage: "創建魚缸日與時間（1 小時後～30 天內），另有「今晚 8 點／明天 10:00／3 天後 10:00」快選。"
        ),
        ComponentItem(
            id: "swiftui.multidatepicker",
            name: "MultiDatePicker",
            usage: "「換水／保養日」：在日曆上勾選今天起 30 天內要換水的日子（最多 7 天），摘要與水族館都會列出照顧行程。"
        ),
        ComponentItem(
            id: "swiftui.stepper",
            name: "Stepper",
            usage: "魚隻數量 1–24 尾；超過魚缸容量時卡片先提醒，按「創建魚缸」再由 alert 擋下。"
        ),
        ComponentItem(
            id: "swiftui.texteditor",
            name: "TextEditor",
            usage: "照顧備註（給家人的話），最多 100 個字並顯示字數。"
        ),
        ComponentItem(
            id: "swiftui.contextmenu",
            name: "contextMenu",
            usage: "長按魚缸或魚缸健檢：複製造景清單、隨機造景（保證合格）、清空重設。"
        ),
        ComponentItem(
            id: "swiftui.alert",
            name: "alert",
            usage: "魚太多、水質／氧氣／舒適度未達 70（附教練建議）、名稱或日期不合格、創建魚缸確認、創建魚缸成功、餵太多的提醒。"
        ),
        ComponentItem(
            id: "swiftui.photopicker",
            name: "PhotoPicker",
            usage: "「背景照片」：用 PhotosPicker 從相簿挑一張照片貼在魚缸玻璃後面當背景板（可換一張或移除）。"
        ),
        ComponentItem(
            id: "swiftui.colorpicker",
            name: "ColorPicker",
            usage: "「LED 燈光顏色」：整缸水色、光暈、光線與霓虹礁岩的珊瑚都會跟著這個顏色發光。"
        ),
    ]

    static let uiKit: [ComponentItem] = [
        ComponentItem(
            id: "uikit.uibutton",
            name: "UIButton",
            usage: "「創建魚缸」主要按鈕，以及成功提示裡的「再造一缸」重設流程。"
        ),
        ComponentItem(
            id: "uikit.uitextfield",
            name: "UITextField",
            usage: "魚缸名稱輸入（最多 14 字），深海藍圓角外框、左側圖示、清除按鈕與完成鍵。"
        ),
        ComponentItem(
            id: "uikit.uislider",
            name: "UISlider",
            usage: "水溫滑桿 18–30°C，拖曳時即時顯示，放開後自動對齊 0.5°C。"
        ),
        ComponentItem(
            id: "uikit.uiswitch",
            name: "UISwitch",
            usage: "打氣石開關（氧氣 +24），切換後下方的「生態預估」分數與星等即時更新。"
        ),
        ComponentItem(
            id: "uikit.uisegmentedcontrol",
            name: "UISegmentedControl",
            usage: "魚缸尺寸：小型缸／中型缸／大型缸，選取色為水藍。"
        ),
        ComponentItem(
            id: "uikit.uidatepicker",
            name: "UIDatePicker",
            usage: "創建魚缸日與時間（compact 樣式），最早 1 小時後、最晚 30 天內。"
        ),
        ComponentItem(
            id: "uikit.uitextview",
            name: "UITextView",
            usage: "照顧備註，含 placeholder、字數計數與 100 字上限。"
        ),
        ComponentItem(
            id: "uikit.uistepper",
            name: "UIStepper",
            usage: "魚隻數量 1–24 尾，旁邊同步顯示尾數；超過容量時分數下降並在創建魚缸時提醒。"
        ),
        ComponentItem(
            id: "uikit.uialertcontroller",
            name: "UIAlertController",
            usage: "魚太多、水質／氧氣／舒適度不足、創建魚缸確認與創建魚缸成功等提示。"
        ),
        ComponentItem(
            id: "uikit.pulldownbutton",
            name: "Pull Down Button",
            usage: "造景主題選單：UIButton + UIMenu，選完後手動更新按鈕標題與主題說明。"
        ),
        ComponentItem(
            id: "uikit.popupbutton",
            name: "Pop Up Button",
            usage: "魚種選單：changesSelectionAsPrimaryAction = true，選取後按鈕標題自動同步。"
        ),
    ]
}
