import SwiftUI
import UIKit

@main
struct AquaLabApp: App {
    @State private var store = AquariumStore()

    init() {
        Self.configureAppearance()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                // AquaLab 是深海色系，固定深色讓系統元件（alert、日期選擇器、鍵盤）與自訂配色一致。
                .preferredColorScheme(.dark)
        }
    }

    /// 讓 SwiftUI 與 UIKit 分頁共用同一套導覽列、分頁列與分段控制項配色。
    private static func configureAppearance() {
        let background = Theme.UI.background
        let textPrimary = Theme.UI.textPrimary
        let textSecondary = Theme.UI.textSecondary
        let aqua = Theme.UI.aqua

        let tabBar = UITabBarAppearance()
        tabBar.configureWithOpaqueBackground()
        tabBar.backgroundColor = background
        tabBar.shadowColor = UIColor(white: 1, alpha: 0.08)
        let item = tabBar.stackedLayoutAppearance
        item.normal.iconColor = textSecondary.withAlphaComponent(0.7)
        item.normal.titleTextAttributes = [.foregroundColor: textSecondary.withAlphaComponent(0.8)]
        item.selected.iconColor = aqua
        item.selected.titleTextAttributes = [.foregroundColor: aqua]
        UITabBar.appearance().standardAppearance = tabBar
        UITabBar.appearance().scrollEdgeAppearance = tabBar

        let navBar = UINavigationBarAppearance()
        navBar.configureWithDefaultBackground()
        navBar.backgroundColor = background.withAlphaComponent(0.94)
        navBar.titleTextAttributes = [.foregroundColor: textPrimary]
        navBar.largeTitleTextAttributes = [.foregroundColor: textPrimary]
        navBar.shadowColor = .clear
        UINavigationBar.appearance().standardAppearance = navBar
        UINavigationBar.appearance().scrollEdgeAppearance = navBar
        UINavigationBar.appearance().compactAppearance = navBar
        UINavigationBar.appearance().tintColor = aqua

        UISegmentedControl.appearance().selectedSegmentTintColor = aqua
        UISegmentedControl.appearance().setTitleTextAttributes(
            [.foregroundColor: Theme.UI.background, .font: UIFont.systemFont(ofSize: 14, weight: .bold)],
            for: .selected
        )
        UISegmentedControl.appearance().setTitleTextAttributes(
            [.foregroundColor: textSecondary, .font: UIFont.systemFont(ofSize: 14, weight: .semibold)],
            for: .normal
        )
        UISegmentedControl.appearance().backgroundColor = Theme.UI.surface
    }
}
