import SwiftUI
import UIKit

/// AquaLab 的深海色系：午夜藍綠底、水藍與珊瑚橘點綴。
enum Theme {
    static let ink = Color(rgbHex: 0x031018)
    static let surface = Color(rgbHex: 0x0E2B37)
    static let surfaceHigh = Color(rgbHex: 0x143B4A)
    static let field = Color(rgbHex: 0x081F2A)
    static let textPrimary = Color(rgbHex: 0xEAF7F7)
    static let textSecondary = Color(rgbHex: 0x9FC4CC)
    static let textTertiary = Color(rgbHex: 0x6F959E)
    static let aqua = Color(rgbHex: 0x3DDCC8)
    static let aquaDeep = Color(rgbHex: 0x18A99B)
    static let coral = Color(rgbHex: 0xFF8A65)
    static let sand = Color(rgbHex: 0xF2D8A7)
    static let gold = Color(rgbHex: 0xFFD166)
    static let violet = Color(rgbHex: 0x9A8CFF)
    static let danger = Color(rgbHex: 0xFF6B7A)

    static let background = LinearGradient(
        colors: [Color(rgbHex: 0x031018), Color(rgbHex: 0x072430), Color(rgbHex: 0x0B3340)],
        startPoint: .top,
        endPoint: .bottom
    )

    /// UIKit 版本的相同色票。
    enum UI {
        static let background = UIColor(rgbHex: 0x072430)
        static let surface = UIColor(rgbHex: 0x0E2B37)
        static let field = UIColor(rgbHex: 0x081F2A)
        static let textPrimary = UIColor(rgbHex: 0xEAF7F7)
        static let textSecondary = UIColor(rgbHex: 0x9FC4CC)
        static let aqua = UIColor(rgbHex: 0x3DDCC8)
        static let aquaDeep = UIColor(rgbHex: 0x18A99B)
        static let coral = UIColor(rgbHex: 0xFF8A65)
        static let gold = UIColor(rgbHex: 0xFFD166)
        static let danger = UIColor(rgbHex: 0xFF6B7A)
        static let hairline = UIColor(white: 1, alpha: 0.10)
    }
}

extension Color {
    init(rgbHex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((rgbHex >> 16) & 0xFF) / 255,
            green: Double((rgbHex >> 8) & 0xFF) / 255,
            blue: Double(rgbHex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

extension UIColor {
    convenience init(rgbHex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((rgbHex >> 16) & 0xFF) / 255,
            green: CGFloat((rgbHex >> 8) & 0xFF) / 255,
            blue: CGFloat(rgbHex & 0xFF) / 255,
            alpha: alpha
        )
    }
}

extension TankTint {
    var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: 1)
    }

    var uiColor: UIColor {
        UIColor(red: CGFloat(red), green: CGFloat(green), blue: CGFloat(blue), alpha: 1)
    }

    /// 從 ColorPicker 的 Color 取出 sRGB 分量；取不到時退回預設水藍。
    init(color: Color) {
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        let uiColor = UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark))
        if uiColor.getRed(&r, green: &g, blue: &b, alpha: &a) {
            self.init(red: Double(r), green: Double(g), blue: Double(b))
        } else {
            self = .aqua
        }
    }
}

/// 按下去會微微縮小的按鈕樣式。
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .opacity(configuration.isPressed ? 0.86 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

/// 收起鍵盤的共用小工具。
@MainActor
func hideKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}
