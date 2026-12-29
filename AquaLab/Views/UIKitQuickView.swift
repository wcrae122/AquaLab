import SwiftUI

/// 把純 UIKit 的 `UIKitAquariumViewController` 嵌進 SwiftUI 的分頁裡。
struct UIKitQuickView: UIViewControllerRepresentable {
    @Environment(AquariumStore.self) private var store

    func makeUIViewController(context: Context) -> UIKitAquariumViewController {
        UIKitAquariumViewController(store: store)
    }

    func updateUIViewController(_ uiViewController: UIKitAquariumViewController, context: Context) {
        // 這個表單的狀態都由 UIKit 控制項自己持有，不需要從 SwiftUI 同步。
    }
}
