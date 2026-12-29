import SwiftUI

/// 「輸入元件一覽」：對照題目要求，列出 SwiftUI 與 UIKit 兩組輸入元件各自用在哪裡。
struct ComponentChecklistView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    headerCard
                    section(
                        title: "SwiftUI 元件",
                        subtitle: "「造景」分頁",
                        tint: Theme.aqua,
                        items: ComponentCatalog.swiftUI
                    )
                    section(
                        title: "UIKit 元件",
                        subtitle: "「UIKit 快速開缸」分頁",
                        tint: Theme.gold,
                        items: ComponentCatalog.uiKit
                    )
                    Text("兩組元件共用同一份魚缸、魚種與主題清單、生態引擎（EcologyEngine）、開缸驗證與水族館。")
                        .font(.caption)
                        .foregroundStyle(Theme.textTertiary)
                        .padding(.horizontal, 4)
                }
                .padding(16)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("輸入元件一覽")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            LinearGradient(colors: [Theme.aquaDeep, Color(rgbHex: 0x3E55D6)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .frame(width: 62, height: 62)
                    Image(systemName: "fish.fill")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(.white)
                    Circle().stroke(.white.opacity(0.8), lineWidth: 2).frame(width: 9, height: 9).offset(x: 20, y: -22)
                    Circle().stroke(.white.opacity(0.6), lineWidth: 1.5).frame(width: 5, height: 5).offset(x: 29, y: -10)
                }
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text("把愈多輸入元件放進同一條造景動線")
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("每一列都是 App 裡真的會用到的控制項，不是靜態展示。")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            HStack(spacing: 8) {
                statPill(title: "SwiftUI", value: "\(ComponentCatalog.swiftUI.count) / \(ComponentCatalog.swiftUIRequiredCount)")
                statPill(title: "UIKit", value: "\(ComponentCatalog.uiKit.count) / \(ComponentCatalog.uiKitRequiredCount)")
                statPill(title: "合計", value: "\(ComponentCatalog.swiftUI.count + ComponentCatalog.uiKit.count) 種")
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(rgbHex: 0x124A58), Color(rgbHex: 0x0E2B37)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(.white.opacity(0.08), lineWidth: 1)
                )
        )
    }

    private func statPill(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
            Text(value)
                .font(.system(.subheadline, design: .rounded).weight(.heavy))
                .foregroundStyle(Theme.gold)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Capsule().fill(.white.opacity(0.08)))
    }

    private func section(title: String, subtitle: String, tint: Color, items: [ComponentItem]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(.title3, design: .rounded).weight(.heavy))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Text(subtitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(tint)
            }
            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    itemRow(item, tint: tint)
                    if index < items.count - 1 {
                        Rectangle()
                            .fill(.white.opacity(0.07))
                            .frame(height: 1)
                            .padding(.leading, 36)
                    }
                }
            }
            .padding(.horizontal, 14)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Theme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(.white.opacity(0.07), lineWidth: 1)
                    )
            )
        }
    }

    private func itemRow(_ item: ComponentItem, tint: Color) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .font(.body)
                .foregroundStyle(tint)
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.name)
                    .font(.system(.subheadline, design: .monospaced).weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Text(item.usage)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 12)
    }
}

#Preview {
    ComponentChecklistView()
        .preferredColorScheme(.dark)
}
