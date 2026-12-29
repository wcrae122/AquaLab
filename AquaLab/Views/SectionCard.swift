import SwiftUI

/// 造景頁統一使用的深海圓角卡片：左上角有水藍圖示 + 標題，可帶一段副標。
struct SectionCard<Content: View>: View {
    let title: String
    let systemImage: String
    var subtitle: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 9) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Theme.aqua.opacity(0.16))
                        .frame(width: 30, height: 30)
                    Image(systemName: systemImage)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Theme.aqua)
                }
                Text(title)
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer(minLength: 6)
                if let subtitle {
                    Text(subtitle)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Theme.textTertiary)
                        .multilineTextAlignment(.trailing)
                }
            }
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(.white.opacity(0.07), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.28), radius: 16, x: 0, y: 8)
        )
    }
}

#Preview {
    ZStack {
        Theme.background.ignoresSafeArea()
        SectionCard(title: "魚缸與居民", systemImage: "fish.fill", subtitle: "副標題") {
            Text("卡片內容")
                .foregroundStyle(Theme.textPrimary)
        }
        .padding(16)
    }
    .preferredColorScheme(.dark)
}
