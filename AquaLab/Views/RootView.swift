import SwiftUI

/// 兩個分頁：SwiftUI 造景流程、UIKit 快速開缸表單。
struct RootView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            BuildView()
                .tabItem {
                    Label("造景", systemImage: "fish.fill")
                }
                .tag(0)

            UIKitQuickView()
                // 讓 UIViewController 的深海背景延伸進狀態列與分頁列後方，內容仍由 safeAreaLayoutGuide 避開瀏海與 Tab bar。
                .ignoresSafeArea(edges: [.top, .bottom])
                .tabItem {
                    Label("UIKit 快速開缸", systemImage: "slider.horizontal.3")
                }
                .tag(1)
        }
        .tint(Theme.aqua)
        .onAppear {
            if let tab = DemoLaunch.current.tab {
                selectedTab = tab
            }
        }
    }
}

#Preview {
    RootView()
        .environment(AquariumStore(defaults: UserDefaults(suiteName: "preview.root.aqualab")!))
        .preferredColorScheme(.dark)
}
