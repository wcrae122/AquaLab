import PhotosUI
import SwiftUI
import UIKit

/// 各種會用到的 alert：開缸前問題、餵太多、開缸確認、開缸成功。
enum AquariumAlert: Identifiable {
    case issue(AquariumIssue)
    case overfed
    case confirm
    /// 開缸成功：carry 紀錄（當 id）、累計開缸數與組好的訊息文字。
    case success(AquariumRecord, tanks: Int, message: String)

    var id: String {
        switch self {
        case .issue(let issue):
            switch issue {
            case .missingName: return "issue-missingName"
            case .nameTooLong: return "issue-nameTooLong"
            case .noFish: return "issue-noFish"
            case .overstocked: return "issue-overstocked"
            case .unbalanced(let problems): return "issue-unbalanced-\(problems.map(\.rawValue).joined(separator: "-"))"
            case .setupTooSoon: return "issue-setupTooSoon"
            case .setupTooFar: return "issue-setupTooFar"
            case .maintenanceTooFar: return "issue-maintenanceTooFar"
            case .noteTooLong: return "issue-noteTooLong"
            }
        case .overfed:
            return "overfed"
        case .confirm:
            return "confirm"
        case .success(let record, _, _):
            return "success-\(record.id.uuidString)"
        }
    }
}

/// 「造景」分頁：把所有 SwiftUI 輸入元件放進同一條設計動線，
/// 上方是會動的魚缸與餵食／換水互動，下方是即時「魚缸健檢」與開缸按鈕。
struct BuildView: View {
    @Environment(AquariumStore.self) private var store
    @AppStorage("aqualab.soundEnabled") private var soundEnabled = true

    @State private var draft = AquariumDraft()
    @State private var activeAlert: AquariumAlert?
    @State private var tankTrigger = 0
    @State private var fullness: Double = 0
    @State private var feedingStart: Date?
    @State private var waterChangeStart: Date?
    @State private var showCollection = false
    @State private var showChecklist = false
    @State private var toastMessage: String?
    @State private var toastDismissTask: Task<Void, Never>?
    /// MultiDatePicker 的選取集合（年月日）；換算成 `draft.maintenanceDates` 後列入照顧行程。
    @State private var multiSelection: Set<DateComponents> = []
    /// PhotosPicker 選到的照片；載入並縮圖後存進 `draft.backdropPhotoData`。
    @State private var photoItem: PhotosPickerItem?
    @State private var isLoadingPhoto = false

    private var report: EcologyReport {
        EcologyEngine.report(for: draft)
    }

    private var tankConfiguration: TankConfiguration {
        TankConfiguration(draft: draft)
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 18) {
                        heroCard
                            .id("hero")
                        nameCard
                            .id("name")
                        residentsCard
                            .id("residents")
                        environmentCard
                            .id("environment")
                        lightCard
                            .id("light")
                        scheduleCard
                            .id("schedule")
                        noteCard
                            .id("note")
                        healthCard
                            .id("health")
                            .contextMenu { tankContextMenu }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.interactively)
                .background(Theme.background.ignoresSafeArea())
                .safeAreaInset(edge: .bottom, spacing: 0) { openBar }
                .overlay(alignment: .top) { toastView }
                .navigationTitle("AquaLab 水族造景")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { toolbarContent }
                .sheet(isPresented: $showCollection) { AquariumCollectionView() }
                .sheet(isPresented: $showChecklist) { ComponentChecklistView() }
                .alert(item: $activeAlert) { alertContent(for: $0) }
                .onAppear { handleAppear(proxy: proxy) }
                .onChange(of: draft) { oldValue, newValue in
                    playSound(for: oldValue, newValue)
                }
                .onChange(of: soundEnabled) { _, newValue in
                    SoundPlayer.shared.isEnabled = newValue
                }
            }
        }
    }

    // MARK: - 頂部：會動的魚缸

    private var heroCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(rgbHex: 0x10404F), Color(rgbHex: 0x071C28)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // 背景泡泡裝飾
            Group {
                Circle().stroke(.white.opacity(0.08), lineWidth: 2).frame(width: 54, height: 54).offset(x: 138, y: -190)
                Circle().stroke(.white.opacity(0.06), lineWidth: 2).frame(width: 26, height: 26).offset(x: 156, y: -140)
                Circle().fill(.white.opacity(0.05)).frame(width: 90, height: 90).offset(x: -146, y: 170)
                Circle().stroke(.white.opacity(0.07), lineWidth: 2).frame(width: 38, height: 38).offset(x: -140, y: -176)
            }
            .allowsHitTesting(false)

            VStack(spacing: 12) {
                HStack {
                    Text("LIVE TANK")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .tracking(2)
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    Text("\(draft.tankSize.title)・\(draft.theme.title)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(.white.opacity(0.12)))
                }
                .padding(.horizontal, 6)

                KeyframeAnimator(initialValue: TankWiggleValues(), trigger: tankTrigger) { values in
                    TankView(
                        configuration: tankConfiguration,
                        animated: true,
                        feedingStart: feedingStart,
                        waterChangeStart: waterChangeStart
                    )
                    .rotationEffect(.degrees(values.angle), anchor: UnitPoint(x: 0.5, y: 0.9))
                    .offset(y: values.lift)
                } keyframes: { _ in
                    KeyframeTrack(\.angle) {
                        CubicKeyframe(-1.8, duration: 0.09)
                        CubicKeyframe(1.6, duration: 0.13)
                        CubicKeyframe(-1.2, duration: 0.12)
                        CubicKeyframe(0.9, duration: 0.11)
                        CubicKeyframe(-0.4, duration: 0.09)
                        CubicKeyframe(0, duration: 0.08)
                    }
                    KeyframeTrack(\.lift) {
                        CubicKeyframe(-6, duration: 0.09)
                        CubicKeyframe(0, duration: 0.09)
                        CubicKeyframe(-4, duration: 0.13)
                        CubicKeyframe(0, duration: 0.13)
                        CubicKeyframe(-2, duration: 0.12)
                        CubicKeyframe(0, duration: 0.12)
                    }
                }

                fullnessBar

                HStack(spacing: 10) {
                    Button(action: feed) {
                        Label("餵食", systemImage: "fish.fill")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.ink)
                            .padding(.horizontal, 22)
                            .padding(.vertical, 11)
                            .background(
                                Capsule().fill(
                                    LinearGradient(colors: [Theme.gold, Theme.coral], startPoint: .topLeading, endPoint: .bottomTrailing)
                                )
                            )
                            .shadow(color: Theme.coral.opacity(0.38), radius: 8, x: 0, y: 4)
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityIdentifier("button.feed")

                    Button(action: changeWater) {
                        Label("換水", systemImage: "drop.fill")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.aqua)
                            .padding(.horizontal, 22)
                            .padding(.vertical, 11)
                            .background(Capsule().fill(Theme.aqua.opacity(0.14)))
                            .overlay(Capsule().stroke(Theme.aqua.opacity(0.35), lineWidth: 1))
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityIdentifier("button.changeWater")
                }

                Text("長按魚缸：複製造景清單、隨機造景、清空重設")
                    .font(.caption2)
                    .foregroundStyle(Theme.textTertiary)
            }
            .padding(.vertical, 16)
            .padding(.horizontal, 14)
        }
        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .stroke(.white.opacity(0.10), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.35), radius: 24, x: 0, y: 14)
        .contextMenu { tankContextMenu }
    }

    private var fullnessBar: some View {
        HStack(spacing: 8) {
            Text("飽足度")
                .font(.caption2.weight(.bold))
                .foregroundStyle(Theme.textSecondary)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.10))
                    Capsule()
                        .fill(
                            LinearGradient(colors: [Theme.aqua, Theme.coral], startPoint: .leading, endPoint: .trailing)
                        )
                        .frame(width: max(6, geo.size.width * CGFloat(fullness / 100)))
                        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: fullness)
                }
            }
            .frame(height: 8)
            Text("\(Int(fullness))%")
                .font(.caption2.weight(.heavy))
                .foregroundStyle(fullness >= 100 ? Theme.coral : Theme.aqua)
                .frame(width: 38, alignment: .trailing)
                .contentTransition(.numericText())
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.white.opacity(0.07))
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("飽足度 \(Int(fullness))%")
    }

    // MARK: - 1. 魚缸名稱（TextField）

    private var nameCard: some View {
        SectionCard(title: "魚缸名稱", systemImage: "tag.fill", subtitle: "必填・最多 \(EcologyEngine.maxTankNameLength) 個字") {
            HStack(spacing: 10) {
                Image(systemName: "pencil.line")
                    .foregroundStyle(Theme.aqua)
                TextField("例如：小藍的家", text: $draft.tankName)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .tint(Theme.aqua)
                    .submitLabel(.done)
                    .accessibilityIdentifier("textfield.tankName")
                    .onChange(of: draft.tankName) { _, newValue in
                        if newValue.count > EcologyEngine.maxTankNameLength {
                            draft.tankName = String(newValue.prefix(EcologyEngine.maxTankNameLength))
                        }
                    }
                if !draft.tankName.isEmpty {
                    Button {
                        draft.tankName = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Theme.textTertiary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("清除魚缸名稱")
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .background(fieldBackground)

            Text("名字會顯示在魚缸健檢、分享文字和「我的水族館」裡。")
                .font(.caption)
                .foregroundStyle(Theme.textTertiary)
        }
    }

    private var fieldBackground: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(Theme.field)
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(.white.opacity(0.08), lineWidth: 1)
            )
    }

    private func fieldLabel(_ title: String, trailing: String? = nil) -> some View {
        HStack {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.textSecondary)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
    }

    // MARK: - 2. 魚缸與居民（Picker × 3 + Stepper）

    private var residentsCard: some View {
        let species = draft.species
        let tank = draft.tankSize
        let overstocked = draft.fishCount > report.maxFishCount

        return SectionCard(title: "魚缸與居民", systemImage: "fish.fill", subtitle: "容量 \(tank.capacity) 單位") {
            VStack(alignment: .leading, spacing: 8) {
                rowTitle("魚缸尺寸", value: "\(tank.shortTitle)・\(tank.capacity) 空間單位")
                Picker("魚缸尺寸", selection: $draft.tankSize) {
                    ForEach(TankSize.allCases) { size in
                        Text(size.title).tag(size)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .accessibilityIdentifier("picker.tankSize")
            }

            VStack(alignment: .leading, spacing: 6) {
                fieldLabel("魚種", trailing: "理想水溫 \(EcologyEngine.temperatureText(species.idealTemperature))")
                Picker("魚種", selection: $draft.species) {
                    ForEach(FishSpecies.allCases) { item in
                        Text("\(item.title)・\(item.tagline)").tag(item)
                    }
                }
                .pickerStyle(.menu)
                .tint(Theme.textPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(fieldBackground)
                .accessibilityIdentifier("picker.species")
            }

            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .foregroundStyle(Theme.gold)
                Text(species.tagline)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                Spacer(minLength: 0)
                tag("每尾 \(spaceText(species.spacePerFish)) 單位", color: Theme.aqua)
            }

            divider

            VStack(alignment: .leading, spacing: 6) {
                fieldLabel("造景主題")
                Picker("造景主題", selection: $draft.theme) {
                    ForEach(AquariumTheme.allCases) { item in
                        Text(item.title).tag(item)
                    }
                }
                .pickerStyle(.menu)
                .tint(Theme.textPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(fieldBackground)
                .accessibilityIdentifier("picker.theme")
            }

            HStack(spacing: 8) {
                Image(systemName: "leaf.fill")
                    .foregroundStyle(draft.theme.plantTint.lightened(0.15).color)
                Text(draft.theme.tagline)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                Spacer(minLength: 0)
            }

            divider

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("魚隻數量")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Text("每次 +1，範圍 \(EcologyEngine.minFishCount)–\(EcologyEngine.maxFishCount) 尾")
                            .font(.caption)
                            .foregroundStyle(Theme.textTertiary)
                    }
                    Spacer(minLength: 6)
                    Stepper(value: $draft.fishCount, in: EcologyEngine.minFishCount...EcologyEngine.maxFishCount, step: 1) {
                        Text("\(draft.fishCount) 尾")
                            .font(.system(size: 18, weight: .heavy, design: .rounded))
                            .foregroundStyle(overstocked ? Theme.danger : Theme.gold)
                            .contentTransition(.numericText())
                            .frame(minWidth: 58, alignment: .trailing)
                    }
                    .accessibilityLabel("魚隻數量")
                    .accessibilityValue("\(draft.fishCount) 尾")
                    .accessibilityIdentifier("stepper.fishCount")
                }

                Text(fishHint(overstocked: overstocked))
                    .font(.caption.weight(overstocked ? .bold : .regular))
                    .foregroundStyle(overstocked ? Theme.danger : Theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func fishHint(overstocked: Bool) -> String {
        let species = draft.species
        if overstocked {
            return "⚠️ \(draft.tankSize.title)最多只能養 \(report.maxFishCount) 尾\(species.title)，目前多出 \(draft.fishCount - report.maxFishCount) 尾；按「開缸」時會跳出 alert 提醒你調整。"
        }
        let remaining = report.maxFishCount - draft.fishCount
        return "這個缸最多可養 \(report.maxFishCount) 尾\(species.title)，目前空間使用 \(EcologyEngine.percentText(report.loadRatio))，還可以再加 \(remaining) 尾。"
    }

    private func rowTitle(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            Spacer()
            Text(value)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
        }
    }

    private func tag(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.caption2.weight(.bold))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(color.opacity(0.14)))
            .fixedSize()
    }

    private var divider: some View {
        Rectangle()
            .fill(.white.opacity(0.08))
            .frame(height: 1)
            .padding(.vertical, 2)
    }

    private func spaceText(_ value: Double) -> String {
        value == value.rounded() ? String(format: "%.0f", value) : String(format: "%.1f", value)
    }

    // MARK: - 3. 環境與設備（Slider × 2 + Toggle × 4）

    private var environmentCard: some View {
        let species = draft.species
        let tempOff = abs(EcologyEngine.clampedTemperature(draft.waterTemperature) - species.idealTemperature)

        return SectionCard(title: "環境與設備", systemImage: "thermometer.medium") {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("水溫")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Text(EcologyEngine.temperatureText(EcologyEngine.clampedTemperature(draft.waterTemperature)))
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundStyle(tempOff > 0.75 ? Theme.coral : Theme.aqua)
                        .contentTransition(.numericText())
                }
                Slider(
                    value: $draft.waterTemperature,
                    in: EcologyEngine.minTemperature...EcologyEngine.maxTemperature,
                    step: EcologyEngine.temperatureStep
                )
                .tint(Theme.coral)
                .accessibilityLabel("水溫")
                .accessibilityValue(EcologyEngine.temperatureText(draft.waterTemperature))
                .accessibilityIdentifier("slider.temperature")
                HStack {
                    Text("18°C")
                    Spacer()
                    Text("\(species.title)理想 \(EcologyEngine.temperatureText(species.idealTemperature))")
                        .foregroundStyle(Theme.gold)
                    Spacer()
                    Text("30°C")
                }
                .font(.caption2)
                .foregroundStyle(Theme.textTertiary)
                Text(tempOff > 0.75 ? "離\(species.title)的理想水溫差了 \(String(format: "%.1f", tempOff))°C，舒適度會被扣分。" : "水溫正對\(species.title)的胃口，舒適度加分中。")
                    .font(.caption)
                    .foregroundStyle(tempOff > 0.75 ? Theme.coral : Theme.textTertiary)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("LED 燈光亮度")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Text("\(Int(EcologyEngine.clampedBrightness(draft.lightBrightness)))%")
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.gold)
                        .contentTransition(.numericText())
                }
                Slider(
                    value: $draft.lightBrightness,
                    in: EcologyEngine.minBrightness...EcologyEngine.maxBrightness,
                    step: EcologyEngine.brightnessStep
                )
                .tint(Theme.gold)
                .accessibilityLabel("LED 燈光亮度")
                .accessibilityValue("\(Int(draft.lightBrightness))%")
                .accessibilityIdentifier("slider.brightness")
                HStack {
                    Text("20% 微光")
                    Spacer()
                    Text("每格 10%")
                    Spacer()
                    Text("100% 全亮")
                }
                .font(.caption2)
                .foregroundStyle(Theme.textTertiary)
            }

            divider

            VStack(spacing: 0) {
                equipmentRow(
                    icon: "wind",
                    tint: Theme.aqua,
                    title: "打氣石",
                    badge: "氧氣 +\(EcologyEngine.aeratorOxygenBonus)",
                    caption: "魚缸會冒出氣泡，魚也游得更起勁",
                    isOn: $draft.aerator,
                    identifier: "toggle.aerator"
                )
                divider
                equipmentRow(
                    icon: "aqi.medium",
                    tint: Theme.aqua,
                    title: "過濾器",
                    badge: "水質 +\(EcologyEngine.filterWaterBonus)",
                    caption: "右上角多一個過濾盒，水質與氧氣都加分",
                    isOn: $draft.filter,
                    identifier: "toggle.filter"
                )
                divider
                equipmentRow(
                    icon: "leaf.fill",
                    tint: draft.theme.plantTint.lightened(0.15).color,
                    title: "水草",
                    badge: "氧氣 +\(EcologyEngine.plantsOxygenBonus)・水質 +\(EcologyEngine.plantsWaterBonus)",
                    caption: "魚缸裡長出會搖擺的水草，舒適度再 +\(EcologyEngine.plantsComfortBonus)",
                    isOn: $draft.livePlants,
                    identifier: "toggle.plants"
                )
                divider
                equipmentRow(
                    icon: "thermometer.medium",
                    tint: Theme.coral,
                    title: "加熱棒",
                    badge: "舒適度 +\(EcologyEngine.heaterComfortBonus)",
                    caption: "左下角多一根發光的加熱棒，天冷水溫不下降",
                    isOn: $draft.heater,
                    identifier: "toggle.heater"
                )
            }
        }
    }

    private func equipmentRow(
        icon: String,
        tint: Color,
        title: String,
        badge: String,
        caption: String,
        isOn: Binding<Bool>,
        identifier: String
    ) -> some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(tint.opacity(0.16))
                    .frame(width: 34, height: 34)
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(tint)
            }
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Text(badge)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Theme.gold)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Theme.gold.opacity(0.14)))
                        .fixedSize()
                }
                Text(caption)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 6)
            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(Theme.aqua)
                .accessibilityLabel(title)
                .accessibilityIdentifier(identifier)
        }
        .padding(.vertical, 8)
    }

    // MARK: - 4. LED 顏色與背景照片（ColorPicker + PhotosPicker）

    private var tintBinding: Binding<Color> {
        Binding(
            get: { draft.ledTint.color },
            set: { draft.ledTint = TankTint(color: $0) }
        )
    }

    private var lightCard: some View {
        SectionCard(title: "LED 燈光顏色與背景照片", systemImage: "paintpalette.fill", subtitle: "選填・免費") {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("LED 燈光顏色")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Text("用 ColorPicker 調燈色：水色、光暈、光線和霓虹礁岩的珊瑚都會跟著變。")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary.opacity(0.85))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 6)
                ColorPicker("LED 燈光顏色", selection: tintBinding, supportsOpacity: false)
                    .labelsHidden()
                    .accessibilityLabel("LED 燈光顏色")
                    .accessibilityIdentifier("colorpicker.ledTint")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(fieldBackground)

            HStack(spacing: 12) {
                backdropThumbnail
                VStack(alignment: .leading, spacing: 2) {
                    Text("背景照片")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Text(draft.backdropPhotoData == nil ? "從相簿挑一張照片，貼在魚缸玻璃後面當背景板" : "這張照片會貼在魚缸後面，也會存進「我的水族館」")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary.opacity(0.85))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 6) {
                    PhotosPicker(selection: $photoItem, matching: .images, photoLibrary: .shared()) {
                        HStack(spacing: 5) {
                            if isLoadingPhoto {
                                ProgressView()
                                    .controlSize(.small)
                                    .tint(Theme.ink)
                            } else {
                                Image(systemName: draft.backdropPhotoData == nil ? "photo.badge.plus" : "arrow.triangle.2.circlepath")
                            }
                            Text(draft.backdropPhotoData == nil ? "選照片" : "換一張")
                        }
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Theme.aqua))
                    }
                    .buttonStyle(PressableStyle())
                    .disabled(isLoadingPhoto)
                    .accessibilityLabel("從相簿選一張照片當魚缸背景")
                    .accessibilityIdentifier("photopicker.backdrop")

                    if draft.backdropPhotoData != nil && !isLoadingPhoto {
                        Button("移除照片") {
                            withAnimation(.snappy) {
                                draft.backdropPhotoData = nil
                                photoItem = nil
                            }
                            showToast("已移除背景照片")
                        }
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.danger)
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("button.removePhoto")
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(fieldBackground)

            Text("照片只會縮成 256 px 小圖存在這台手機的水族館裡，不會上傳。")
                .font(.caption2)
                .foregroundStyle(Theme.textTertiary)
        }
        .onChange(of: photoItem) { _, newItem in
            loadPhoto(from: newItem)
        }
    }

    @ViewBuilder
    private var backdropThumbnail: some View {
        if let data = draft.backdropPhotoData, let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 54, height: 46)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(.white.opacity(0.8), lineWidth: 2)
                )
                .shadow(color: .black.opacity(0.3), radius: 4, x: 0, y: 2)
                .accessibilityLabel("背景照片預覽")
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Theme.surfaceHigh)
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.title3)
                    .foregroundStyle(Theme.aqua)
            }
            .frame(width: 54, height: 46)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(.white.opacity(0.12), lineWidth: 1)
            )
            .accessibilityHidden(true)
        }
    }

    /// 把 PhotosPicker 選到的照片載入、縮成 256 px 小圖後存進草稿。
    private func loadPhoto(from item: PhotosPickerItem?) {
        guard let item else { return }
        isLoadingPhoto = true
        Task { @MainActor in
            defer { isLoadingPhoto = false }
            do {
                guard let original = try await item.loadTransferable(type: Data.self) else {
                    showToast("讀不到這張照片，換一張試試")
                    return
                }
                guard let prepared = PhotoSticker.prepare(original) else {
                    showToast("這張照片無法使用，換一張試試")
                    return
                }
                withAnimation(.snappy) {
                    draft.backdropPhotoData = prepared
                }
                showToast("背景照片貼上魚缸囉 🖼️")
            } catch {
                showToast("讀不到這張照片，換一張試試")
            }
        }
    }

    // MARK: - 5. 開缸日與換水日（DatePicker + MultiDatePicker）

    private var scheduleCard: some View {
        let dates = draft.sortedMaintenanceDates
        return SectionCard(title: "開缸日與換水日", systemImage: "calendar") {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("開缸日")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Text("DatePicker")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.textTertiary)
                }
                HStack(spacing: 8) {
                    DatePicker(
                        "開缸日",
                        selection: $draft.setupDate,
                        in: Date().addingTimeInterval(EcologyEngine.minLeadTime)...Date().addingTimeInterval(EcologyEngine.maxLeadTime),
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .labelsHidden()
                    .tint(Theme.aqua)
                    .accessibilityIdentifier("datepicker.setup")
                    Spacer(minLength: 0)
                }
                Text("開缸日：\(AquariumSummary.dateTimeText(for: draft.setupDate))（至少 1 小時後、最多 30 天內）")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 8) {
                quickDateButton(title: "今晚 8 點") {
                    draft.setupDate = nextEightPM()
                }
                quickDateButton(title: "明天 10:00") {
                    draft.setupDate = date(daysFromToday: 1, hour: 10)
                }
                quickDateButton(title: "3 天後 10:00") {
                    draft.setupDate = date(daysFromToday: 3, hour: 10)
                }
            }

            divider

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("換水／保養日（MultiDatePicker）")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Spacer(minLength: 6)
                    if draft.maintenanceDates.isEmpty {
                        tag("選填", color: Theme.textSecondary)
                    } else {
                        tag("已排 \(draft.maintenanceDates.count) 天", color: Theme.aqua)
                    }
                }

                MultiDatePicker("換水／保養日", selection: $multiSelection, in: maintenanceRange)
                    .tint(Theme.aqua)
                    .accessibilityIdentifier("multidatepicker.maintenance")
                    .accessibilityLabel("換水與保養日")

                Text(maintenanceHint)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                if !dates.isEmpty {
                    HStack(spacing: 8) {
                        Image(systemName: "drop.fill")
                            .foregroundStyle(Theme.aqua)
                        Text(AquariumSummary.maintenanceText(for: dates))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(2)
                        Spacer(minLength: 4)
                        Button("清除") {
                            withAnimation(.snappy) {
                                multiSelection = []
                                draft.maintenanceDates = []
                            }
                        }
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.danger)
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("button.clearMaintenance")
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Theme.aqua.opacity(0.10))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(Theme.aqua.opacity(0.25), lineWidth: 1)
                            )
                    )
                }
            }
        }
        .onChange(of: multiSelection) { _, newValue in
            var dates = normalizedDates(from: newValue)
            if dates.count > EcologyEngine.maxMaintenanceDays {
                // 最多排 7 天：只保留最早的 7 天，並把選取集合同步回去，日曆上的勾選才會一致。
                dates = Array(dates.prefix(EcologyEngine.maxMaintenanceDays))
                let calendar = Calendar.current
                multiSelection = Set(dates.map { calendar.dateComponents([.year, .month, .day], from: $0) })
                showToast("換水日最多排 \(EcologyEngine.maxMaintenanceDays) 天，已保留最早的 \(EcologyEngine.maxMaintenanceDays) 天")
            }
            guard dates != draft.maintenanceDates else { return }
            withAnimation(.snappy) {
                draft.maintenanceDates = dates
            }
            SoundPlayer.shared.play(.tap)
        }
    }

    private var maintenanceHint: String {
        if draft.maintenanceDates.isEmpty {
            return "在日曆上點選今天起 30 天內要換水的日子（最多 \(EcologyEngine.maxMaintenanceDays) 天）。排好之後，魚缸健檢與「我的水族館」都會列出照顧行程。"
        }
        return "已排 \(draft.maintenanceDates.count) 天：\(AquariumSummary.maintenanceText(for: draft)). 按「清除」可以重新安排。"
    }

    /// MultiDatePicker 可選範圍：今天 00:00 起、到 30 天後 00:00 為止（不含）→ 今天起共 30 天。
    private var maintenanceRange: Range<Date> {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let end = calendar.date(byAdding: .day, value: EcologyEngine.maxLeadDays, to: today) ?? today
        return today..<end
    }

    private func quickDateButton(title: String, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.snappy) { action() }
            SoundPlayer.shared.play(.tick)
        } label: {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(Capsule().fill(Theme.surfaceHigh))
                .overlay(Capsule().stroke(.white.opacity(0.08), lineWidth: 1))
        }
        .buttonStyle(PressableStyle())
    }

    /// 今天起第 N 天的指定時刻（秒數歸零）。
    private func date(daysFromToday: Int, hour: Int, minute: Int = 0) -> Date {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let day = calendar.date(byAdding: .day, value: daysFromToday, to: today) ?? today
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
    }

    /// 今晚 8 點；如果已經不到 1 小時就打烊，改成明天晚上 8 點。
    private func nextEightPM() -> Date {
        let candidate = date(daysFromToday: 0, hour: 20)
        if candidate < Date().addingTimeInterval(EcologyEngine.minLeadTime) {
            return date(daysFromToday: 1, hour: 20)
        }
        return candidate
    }

    /// 把 MultiDatePicker 的 DateComponents 集合換成「每天 00:00、去重、由小到大」的日期陣列。
    private func normalizedDates(from components: Set<DateComponents>) -> [Date] {
        let calendar = Calendar.current
        let dates = components.compactMap { item -> Date? in
            guard let date = calendar.date(from: item) else { return nil }
            return calendar.startOfDay(for: date)
        }
        return Array(Set(dates)).sorted()
    }

    /// 把草稿裡的 maintenanceDates 同步回 MultiDatePicker 的選取集合（展示模式套用範例時使用）。
    private func syncMultiSelection(from dates: [Date]) {
        let calendar = Calendar.current
        multiSelection = Set(dates.map { calendar.dateComponents([.year, .month, .day], from: $0) })
    }

    // MARK: - 6. 照顧備註（TextEditor）

    private var noteCard: some View {
        SectionCard(
            title: "照顧備註",
            systemImage: "text.bubble.fill",
            subtitle: "\(draft.note.count)/\(EcologyEngine.maxNoteLength)"
        ) {
            ZStack(alignment: .topLeading) {
                if draft.note.isEmpty {
                    Text("例如：三天換一次水、飼料一天兩次、妹妹記得不要拍玻璃…")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textTertiary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 14)
                        .allowsHitTesting(false)
                }
                TextEditor(text: $draft.note)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
                    .tint(Theme.aqua)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 88, maxHeight: 120)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 6)
                    .accessibilityIdentifier("texteditor.note")
                    .onChange(of: draft.note) { _, newValue in
                        if newValue.count > EcologyEngine.maxNoteLength {
                            draft.note = String(newValue.prefix(EcologyEngine.maxNoteLength))
                        }
                    }
            }
            .background(fieldBackground)
        }
    }

    // MARK: - 7. 魚缸健檢（沒有價錢，改成三條生態指標）

    private var healthCard: some View {
        let overstocked = draft.fishCount > report.maxFishCount
        return SectionCard(title: "魚缸健檢", systemImage: "heart.text.square.fill", subtitle: "長按有更多動作") {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("預估星等")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Theme.textSecondary)
                        Text(EcologyEngine.starText(report.stars))
                            .font(.system(size: 24, weight: .heavy, design: .rounded))
                            .foregroundStyle(Theme.gold)
                            .contentTransition(.numericText())
                    }
                    Spacer(minLength: 6)
                    VStack(alignment: .trailing, spacing: 1) {
                        HStack(alignment: .firstTextBaseline, spacing: 3) {
                            Text("\(report.score)")
                                .font(.system(size: 36, weight: .heavy, design: .rounded))
                                .foregroundStyle(report.isBalanced ? Theme.textPrimary : Theme.coral)
                                .contentTransition(.numericText())
                            Text("分")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Text(healthStatusText(overstocked: overstocked))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(overstocked ? Theme.danger : (report.isBalanced ? Theme.aqua : Theme.coral))
                    }
                }

                VStack(spacing: 12) {
                    ForEach(EcologyMeter.allCases, id: \.self) { meter in
                        meterRow(meter)
                    }
                }

                divider

                VStack(spacing: 8) {
                    summaryRow("魚缸尺寸", "\(draft.tankSize.title)（\(draft.tankSize.capacity) 空間單位）")
                    summaryRow("空間使用", "\(EcologyEngine.percentText(report.loadRatio))（\(draft.fishCount) / \(draft.tankSize.capacity) 單位・最多 \(report.maxFishCount) 尾\(draft.species.title)）", highlight: draft.fishCount > report.maxFishCount)
                    summaryRow("開缸日", AquariumSummary.dateTimeText(for: draft.setupDate))
                    summaryRow("換水／保養日", AquariumSummary.maintenanceText(for: draft))
                    summaryRow("設備", draft.equipmentText)
                    summaryRow("背景照片", draft.hasPhotoBackdrop ? "有（自訂照片）" : "無")
                    if !draft.trimmedNote.isEmpty {
                        summaryRow("備註", draft.trimmedNote)
                    }
                }

                coachSection(overstocked: overstocked)

                HStack(spacing: 6) {
                    Image(systemName: "hand.tap.fill")
                    Text("長按卡片：複製造景清單、隨機造景、清空重設")
                }
                .font(.caption2)
                .foregroundStyle(Theme.textTertiary)
            }
        }
    }

    private func healthStatusText(overstocked: Bool) -> String {
        if overstocked {
            return "魚太多，開缸前要再減 \(draft.fishCount - report.maxFishCount) 尾"
        }
        return report.isBalanced ? "三項都過關，可以開缸！" : "三項都要 ≥ \(EcologyEngine.passThreshold) 才能開缸"
    }

    private func meterRow(_ meter: EcologyMeter) -> some View {
        let value = report.value(for: meter)
        let passed = value >= EcologyEngine.passThreshold
        let color = passed ? Theme.aqua : Theme.danger
        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Image(systemName: meter.symbol)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(color)
                    .frame(width: 16)
                Text(meter.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Text(passed ? "過關" : "還差 \(EcologyEngine.passThreshold - value)")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(color)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(color.opacity(0.14)))
                Text("\(value)")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundStyle(color)
                    .frame(minWidth: 34, alignment: .trailing)
                    .contentTransition(.numericText())
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.08))
                    Capsule()
                        .fill(LinearGradient(colors: passed ? [Theme.aquaDeep, Theme.aqua] : [Theme.coral, Theme.danger], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(6, geo.size.width * CGFloat(value) / 100))
                        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: value)
                    Rectangle()
                        .fill(.white.opacity(0.55))
                        .frame(width: 1.5, height: 12)
                        .offset(x: geo.size.width * CGFloat(EcologyEngine.passThreshold) / 100)
                }
            }
            .frame(height: 9)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(meter.title) \(value) 分，\(passed ? "過關" : "未達 \(EcologyEngine.passThreshold) 分")")
    }

    private func summaryRow(_ title: String, _ value: String, highlight: Bool = false) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(title)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
            Spacer(minLength: 8)
            Text(value)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(highlight ? Theme.danger : Theme.textPrimary)
                .multilineTextAlignment(.trailing)
        }
    }

    @ViewBuilder
    private func coachSection(overstocked: Bool) -> some View {
        if overstocked {
            let excess = draft.fishCount - report.maxFishCount
            VStack(alignment: .leading, spacing: 7) {
                Label("魚太多了", systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Theme.danger)
                Text("「開缸」時會擋下：\(draft.tankSize.title)最多只能養 \(report.maxFishCount) 尾\(draft.species.title)，請先減少 \(excess) 尾，或換成更大的魚缸／更小的魚種。")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.danger.opacity(0.10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Theme.danger.opacity(0.28), lineWidth: 1)
                    )
            )
        } else if !report.isBalanced {
            let tips = EcologyEngine.tips(for: draft, report: report)
            VStack(alignment: .leading, spacing: 7) {
                Label("教練建議", systemImage: "lightbulb.fill")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Theme.gold)
                ForEach(tips, id: \.self) { tip in
                    HStack(alignment: .top, spacing: 6) {
                        Text("・")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(Theme.gold)
                        Text(tip)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.gold.opacity(0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Theme.gold.opacity(0.22), lineWidth: 1)
                    )
            )
        } else if report.stars < 3 {
            let tips = EcologyEngine.threeStarTips(for: report)
            VStack(alignment: .leading, spacing: 7) {
                Label("三星提示", systemImage: "star.fill")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Theme.gold)
                ForEach(tips, id: \.self) { tip in
                    HStack(alignment: .top, spacing: 6) {
                        Text("・")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(Theme.gold)
                        Text(tip)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.gold.opacity(0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Theme.gold.opacity(0.22), lineWidth: 1)
                    )
            )
        } else {
            Label("太完美了！這是一缸三星魚缸，直接開缸吧。", systemImage: "checkmark.seal.fill")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Theme.aqua)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Theme.aqua.opacity(0.10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(Theme.aqua.opacity(0.25), lineWidth: 1)
                        )
                )
        }
    }

    @ViewBuilder
    private var tankContextMenu: some View {
        Button {
            copyScape()
        } label: {
            Label("複製造景清單", systemImage: "doc.on.doc")
        }
        Button {
            randomize()
        } label: {
            Label("隨機造景", systemImage: "dice")
        }
        Button(role: .destructive) {
            resetDraft()
        } label: {
            Label("清空重設", systemImage: "arrow.counterclockwise")
        }
    }

    // MARK: - 底部列

    private var openBar: some View {
        let overstocked = draft.fishCount > report.maxFishCount
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text("生態評分・\(EcologyEngine.starText(report.stars))・\(overstocked ? "魚太多（多 \(draft.fishCount - report.maxFishCount) 尾）" : (report.isBalanced ? "可以開缸" : "還差 \(report.problems.count) 項"))")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(overstocked ? Theme.danger : (report.isBalanced ? Theme.aqua : Theme.coral))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(report.score)")
                        .font(.system(size: 25, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                        .contentTransition(.numericText())
                    Text("分・\(draft.fishCount) 尾\(draft.species.title)・空間 \(EcologyEngine.percentText(report.loadRatio))")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            .animation(.snappy, value: report)

            Spacer(minLength: 0)

            Button(action: openTapped) {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                    Text("開缸")
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                }
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
                .background(
                    Capsule().fill(
                        LinearGradient(colors: [Theme.aqua, Color(rgbHex: 0x8FF0D8)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                )
                .shadow(color: Theme.aqua.opacity(0.4), radius: 10, x: 0, y: 5)
            }
            .fixedSize(horizontal: true, vertical: false)
            .buttonStyle(PressableStyle())
            .accessibilityIdentifier("button.openTank")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial, ignoresSafeAreaEdges: .bottom)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(.white.opacity(0.08))
                .frame(height: 1)
        }
    }

    // MARK: - Toast

    @ViewBuilder
    private var toastView: some View {
        if let toastMessage {
            Text(toastMessage)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Capsule().fill(Theme.aqua))
                .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 4)
                .padding(.top, 8)
                .padding(.horizontal, 24)
                .transition(.move(edge: .top).combined(with: .opacity))
                .allowsHitTesting(false)
        }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button {
                showChecklist = true
            } label: {
                Image(systemName: "checklist")
            }
            .accessibilityLabel("輸入元件一覽")

            Button {
                showCollection = true
            } label: {
                Image(systemName: "tray.full.fill")
            }
            .accessibilityLabel("我的水族館")

            Button {
                soundEnabled.toggle()
                if soundEnabled {
                    SoundPlayer.shared.isEnabled = true
                    SoundPlayer.shared.play(.toggle)
                }
            } label: {
                Image(systemName: soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
            }
            .accessibilityLabel(soundEnabled ? "關閉音效" : "開啟音效")
        }
    }

    // MARK: - Alert

    private func alertContent(for item: AquariumAlert) -> Alert {
        switch item {
        case .issue(let issue):
            return Alert(
                title: Text(issue.title),
                message: Text(AquariumValidator.message(for: issue, draft: draft, report: report)),
                dismissButton: .default(Text("好，我來改"))
            )
        case .overfed:
            return Alert(
                title: Text("吃太飽了！"),
                message: Text("魚缸的飽足度已經 100%，再餵下去飼料會沉底、讓水質變差。按「換水」清一下再餵吧！"),
                dismissButton: .default(Text("知道了"))
            )
        case .confirm:
            return Alert(
                title: Text("確定要開缸嗎？"),
                message: Text(AquariumSummary.confirmationMessage(for: draft, report: report)),
                primaryButton: .default(Text("確認開缸")) { confirmOpen() },
                secondaryButton: .cancel(Text("再看看"))
            )
        case .success(_, _, let message):
            return Alert(
                title: Text("開缸成功！🎉"),
                message: Text(message),
                primaryButton: .default(Text("太期待了")),
                secondaryButton: .default(Text("再造一缸")) { resetDraft() }
            )
        }
    }

    // MARK: - 動作

    private func handleAppear(proxy: ScrollViewProxy) {
        SoundPlayer.shared.isEnabled = soundEnabled
        SoundPlayer.shared.preload()

        let demo = DemoLaunch.current
        guard demo.preset != nil || demo.scroll != nil || demo.alert != nil || demo.history || demo.seedHistory || demo.checklist else {
            return
        }

        if demo.seedHistory, store.records.isEmpty {
            for record in DemoLaunch.sampleRecords().reversed() {
                store.add(record)
            }
        }
        if let name = demo.preset, let preset = DemoLaunch.preset(named: name) {
            draft = preset
            syncMultiSelection(from: preset.maintenanceDates)
            photoItem = nil
            fullness = 0
            feedingStart = nil
            waterChangeStart = nil
        }
        if let anchor = demo.scroll {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                withAnimation(.easeInOut(duration: 0.4)) {
                    proxy.scrollTo(anchor, anchor: .top)
                }
            }
        }
        if let kind = demo.alert {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
                switch kind {
                case "confirm":
                    activeAlert = .confirm
                case "missingName":
                    activeAlert = .issue(.missingName)
                case "overstocked":
                    draft.fishCount = min(EcologyEngine.maxFishCount, report.maxFishCount + 2)
                    let updated = EcologyEngine.report(for: draft)
                    activeAlert = .issue(.overstocked(maxCount: updated.maxFishCount))
                case "unbalanced":
                    draft.aerator = false
                    let updated = EcologyEngine.report(for: draft)
                    activeAlert = .issue(.unbalanced(updated.problems))
                case "feed":
                    feed()
                case "overfed":
                    fullness = 100
                    activeAlert = .overfed
                case "success":
                    let current = EcologyEngine.report(for: draft)
                    let record = AquariumRecord(draft: draft, report: current)
                    let tanks = store.totalTanks + 1
                    let message = AquariumSummary.successMessage(for: record, tanks: tanks)
                    activeAlert = .success(record, tanks: tanks, message: message)
                default:
                    break
                }
            }
        }
        if demo.history {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                showCollection = true
            }
        }
        if demo.checklist {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                showChecklist = true
            }
        }
    }

    /// 餵食：飽足度 +20，飼料落下、魚群游過來；已經 100% 再餵就跳 alert。
    private func feed() {
        if fullness >= 100 {
            SoundPlayer.shared.play(.error)
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            activeAlert = .overfed
            return
        }
        withAnimation(.snappy) {
            fullness = min(100, fullness + 20)
        }
        feedingStart = Date()
        SoundPlayer.shared.play(.feed)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        showToast("開飯囉！魚群都游過來了 🐟")
    }

    /// 換水：飽足度歸零、水花閃亮一下。
    private func changeWater() {
        feedingStart = nil
        waterChangeStart = Date()
        withAnimation(.snappy) {
            fullness = 0
        }
        SoundPlayer.shared.play(.splash)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        showToast("換水完成，水質煥然一新 💧")
    }

    private func randomize() {
        let updated = ScapeRandomizer.randomize(draft)
        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
            draft = updated
        }
        tankTrigger += 1
        feedingStart = nil
        SoundPlayer.shared.play(.pick)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        showToast("隨機造景：\(updated.tankSize.title) × \(updated.species.title) × \(updated.theme.title)（保證合格）")
    }

    private func copyScape() {
        UIPasteboard.general.string = AquariumSummary.scapeText(for: draft, report: report)
        SoundPlayer.shared.play(.toggle)
        showToast("已複製造景清單，快貼給朋友 🐠")
    }

    private func resetDraft() {
        withAnimation(.snappy) {
            draft = AquariumDraft()
            multiSelection = []
            photoItem = nil
            fullness = 0
            feedingStart = nil
            waterChangeStart = nil
        }
        showToast("已重設，再設計一座魚缸吧 🫧")
    }

    private func openTapped() {
        hideKeyboard()
        SoundPlayer.shared.play(.tap)
        if let issue = AquariumValidator.validate(draft, now: Date()) {
            SoundPlayer.shared.play(.error)
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            activeAlert = .issue(issue)
        } else {
            activeAlert = .confirm
        }
    }

    private func confirmOpen() {
        let current = report
        let record = AquariumRecord(draft: draft, report: current)
        let tanks = store.add(record)
        SoundPlayer.shared.play(.success)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        let message = AquariumSummary.successMessage(for: record, tanks: tanks)
        // 等確認 alert 收合後再跳出成功 alert。
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            activeAlert = .success(record, tanks: tanks, message: message)
        }
    }

    private func playSound(for oldValue: AquariumDraft, _ newValue: AquariumDraft) {
        if oldValue.tankSize != newValue.tankSize
            || oldValue.species != newValue.species
            || oldValue.theme != newValue.theme {
            SoundPlayer.shared.play(.tap)
        } else if oldValue.aerator != newValue.aerator
                    || oldValue.filter != newValue.filter
                    || oldValue.livePlants != newValue.livePlants
                    || oldValue.heater != newValue.heater {
            SoundPlayer.shared.play(.toggle)
        } else if oldValue.fishCount != newValue.fishCount
                    || oldValue.waterTemperature != newValue.waterTemperature
                    || oldValue.lightBrightness != newValue.lightBrightness {
            SoundPlayer.shared.play(.tick)
        }
    }

    private func showToast(_ message: String) {
        toastDismissTask?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            toastMessage = message
        }
        toastDismissTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.4))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                toastMessage = nil
            }
        }
    }
}

/// 魚缸搖擺動畫的兩個軌道。
private struct TankWiggleValues {
    var angle: Double = 0
    var lift: Double = 0
}

#Preview {
    BuildView()
        .environment(AquariumStore(defaults: UserDefaults(suiteName: "preview.aqualab")!))
        .preferredColorScheme(.dark)
}
