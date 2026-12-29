import SwiftUI

/// 「我的水族館」：已開缸魚缸的統計 + 列表。
struct AquariumCollectionView: View {
    @Environment(AquariumStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var showClearConfirm = false

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()
                if store.records.isEmpty {
                    emptyState
                } else {
                    listContent
                }
            }
            .navigationTitle("我的水族館")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !store.records.isEmpty {
                        Button("清空", role: .destructive) {
                            showClearConfirm = true
                        }
                        .foregroundStyle(Theme.danger)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .confirmationDialog(
                "要清空水族館裡的所有魚缸嗎？",
                isPresented: $showClearConfirm,
                titleVisibility: .visible
            ) {
                Button("清空全部 \(store.records.count) 座", role: .destructive) {
                    withAnimation(.snappy) { store.clear() }
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("清空後無法復原，開缸數、魚隻數與三星缸數也會一起歸零。")
            }
        }
    }

    private var listContent: some View {
        ScrollView {
            VStack(spacing: 12) {
                statsCard
                    .padding(.bottom, 4)
                ForEach(store.records) { record in
                    AquariumRow(record: record)
                        .contextMenu {
                            Button(role: .destructive) {
                                withAnimation(.snappy) { store.remove(id: record.id) }
                            } label: {
                                Label("拆掉這座魚缸", systemImage: "trash")
                            }
                        }
                }
                Text("長按任一座魚缸可以拆掉")
                    .font(.caption2)
                    .foregroundStyle(Theme.textTertiary)
                    .padding(.top, 2)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 28)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
    }

    private var statsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("水族館履歷", systemImage: "sparkles")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Text("最多保留 \(AquariumStore.maxRecords) 座")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.textTertiary)
            }
            HStack(spacing: 8) {
                statTile(value: "\(store.totalTanks)", unit: "座", title: "已開缸")
                statTile(value: "\(store.totalFish)", unit: "尾", title: "共養魚隻")
                statTile(value: "\(store.threeStarTanks)", unit: "座", title: "三星魚缸")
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

    private func statTile(value: String, unit: String, title: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 21, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.gold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(unit)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.white.opacity(0.07))
        )
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(colors: [Theme.aquaDeep, Color(rgbHex: 0x2D4BB8)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .frame(width: 124, height: 124)
                Image(systemName: "fish.fill")
                    .font(.system(size: 48, weight: .semibold))
                    .foregroundStyle(.white)
                Circle().stroke(.white.opacity(0.7), lineWidth: 2.5).frame(width: 18, height: 18).offset(x: 44, y: -52)
                Circle().stroke(.white.opacity(0.5), lineWidth: 2).frame(width: 10, height: 10).offset(x: 62, y: -28)
            }
            .padding(.bottom, 6)

            Text("我的水族館還空空的")
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundStyle(Theme.textPrimary)
            Text("回造景頁設計一座魚缸，通過三項生態指標後按「開缸」，就會收藏到這裡。")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)
            Button {
                dismiss()
            } label: {
                Text("去造景")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 30)
                    .padding(.vertical, 13)
                    .background(
                        Capsule().fill(
                            LinearGradient(colors: [Theme.aqua, Color(rgbHex: 0x8FF0D8)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                    )
            }
            .buttonStyle(PressableStyle())
            .padding(.top, 4)
        }
        .padding(.bottom, 40)
    }
}

/// 單座已開缸的魚缸：靜態縮圖 + 文字摘要 + 星等。
struct AquariumRow: View {
    let record: AquariumRecord

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(rgbHex: 0x071C28))
                TankView(configuration: record.tankConfiguration, animated: false)
                    .padding(2)
            }
            .frame(width: 112, height: 86)

            VStack(alignment: .leading, spacing: 3) {
                Text(record.tankName)
                    .font(.system(.subheadline, design: .rounded).weight(.heavy))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(record.layoutText)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
                Text("\(record.residentsText)・空間 \(EcologyEngine.percentText(record.loadRatio))")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary.opacity(0.9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text("開缸：\(AquariumSummary.dateTimeText(for: record.setupDate, now: record.createdAt))")
                    .font(.caption2)
                    .foregroundStyle(Theme.textTertiary)
                    .lineLimit(1)
                Text("換水：\(AquariumSummary.maintenanceText(for: record.maintenanceDates))")
                    .font(.caption2)
                    .foregroundStyle(Theme.textTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                HStack(spacing: 6) {
                    Text(EcologyEngine.starText(record.stars))
                        .font(.footnote.weight(.heavy))
                        .foregroundStyle(Theme.gold)
                    Text("\(record.score) 分")
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.gold)
                        .padding(.leading, 2)
                }
                .padding(.top, 1)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(.white.opacity(0.07), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.22), radius: 12, x: 0, y: 5)
        )
    }
}

#Preview {
    AquariumCollectionView()
        .environment(AquariumStore(defaults: UserDefaults(suiteName: "preview.collection.aqualab")!))
        .preferredColorScheme(.dark)
}
