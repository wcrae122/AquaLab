import UIKit

/// 「UIKit 快速開缸」分頁：整個表單都用 UIKit 元件寫成（沒有 SwiftUI 控制項），
/// 但共用同一份魚缸／魚種／主題清單、生態引擎、開缸驗證與水族館。
///
/// 涵蓋的 UIKit 輸入元件：
/// UITextField、Pop Up Button（魚種）、Pull Down Button（造景主題）、UISegmentedControl、UISlider、UISwitch、
/// UIStepper、UIDatePicker、UITextView、UIButton、UIAlertController。
final class UIKitAquariumViewController: UIViewController {
    private let store: AquariumStore

    // MARK: - 控制項

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    private let tankNameField = UITextField()
    private let speciesButton = UIButton(type: .system)
    private let themeButton = UIButton(type: .system)
    private let sizeControl = UISegmentedControl(items: TankSize.allCases.map(\.title))
    private let tempSlider = UISlider()
    private let tempValueLabel = UILabel()
    private let tempHintLabel = UILabel()
    private let aeratorSwitch = UISwitch()
    private let fishCountStepper = UIStepper()
    private let fishCountLabel = UILabel()
    private let fishHintLabel = UILabel()
    private let setupPicker = UIDatePicker()
    private let noteView = UITextView()
    private let notePlaceholderLabel = UILabel()
    private let noteCounterLabel = UILabel()

    private let ecoLabel = UILabel()
    private let ecoDetailLabel = UILabel()
    private let ecoHintLabel = UILabel()
    private let openButton = UIButton(type: .system)

    // MARK: - 狀態

    private var species: FishSpecies = .guppy
    private var theme: AquariumTheme = .meadow
    /// 展示模式只觸發一次。
    private var didRunDemo = false

    private var selectedSize: TankSize {
        let index = max(0, min(sizeControl.selectedSegmentIndex, TankSize.allCases.count - 1))
        return TankSize.allCases[index]
    }

    // MARK: - 初始化

    init(store: AquariumStore) {
        self.store = store
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - 生命週期

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.UI.background
        buildLayout()
        buildForm()
        refreshEcology()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        runDemoIfNeeded()
    }

    /// DEBUG 展示模式：
    /// `-demoTab 1 -demoScroll uikit-bottom` 捲到表單底部；
    /// `-demoTab 1 -demoAlert uikit-confirm`／`uikit-success`／`uikit-unbalanced` 會自動填入範例並跳出 UIAlertController。
    private func runDemoIfNeeded() {
        #if DEBUG
        let demo = DemoLaunch.current
        guard !didRunDemo, demo.tab == 1 else { return }
        if demo.scroll == "uikit-bottom" {
            didRunDemo = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
                guard let self else { return }
                let bottom = self.scrollView.contentSize.height - self.scrollView.bounds.height + self.scrollView.adjustedContentInset.bottom
                self.scrollView.setContentOffset(CGPoint(x: 0, y: max(-self.scrollView.adjustedContentInset.top, bottom)), animated: false)
            }
            return
        }
        guard let kind = demo.alert, ["uikit-confirm", "uikit-success", "uikit-unbalanced"].contains(kind) else { return }
        didRunDemo = true
        tankNameField.text = "小藍的家"
        if kind == "uikit-unbalanced" {
            aeratorSwitch.setOn(false, animated: false)
            refreshEcology()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
            guard let self else { return }
            let draft = self.makeDraft()
            let report = EcologyEngine.report(for: draft)
            if kind == "uikit-success" {
                self.placeOrder(draft: draft, report: report)
            } else {
                self.submitTapped()
            }
        }
        #endif
    }

    // MARK: - 版面

    private func buildLayout() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.keyboardDismissMode = .interactive
        scrollView.alwaysBounceVertical = true
        scrollView.showsVerticalScrollIndicator = false
        scrollView.contentInsetAdjustmentBehavior = .always
        view.addSubview(scrollView)

        contentStack.translatesAutoresizingMaskIntoConstraints = false
        contentStack.axis = .vertical
        contentStack.spacing = 16
        contentStack.alignment = .fill
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 16),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 16),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -16),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -28),
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -32),
        ])
    }

    private func buildForm() {
        let titleLabel = UILabel()
        titleLabel.text = "UIKit 快速開缸"
        titleLabel.font = .systemFont(ofSize: 28, weight: .heavy)
        titleLabel.textColor = Theme.UI.textPrimary

        let subtitleLabel = UILabel()
        subtitleLabel.text = "同一份魚缸、魚種與主題清單，改用純 UIKit 元件打造。所有控制項都直接放在這個 UIViewController 裡，下方的「生態預估」會即時跟著變。"
        subtitleLabel.font = .systemFont(ofSize: 14, weight: .medium)
        subtitleLabel.textColor = Theme.UI.textSecondary
        subtitleLabel.numberOfLines = 0

        let header = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        header.axis = .vertical
        header.spacing = 6
        contentStack.addArrangedSubview(header)
        contentStack.setCustomSpacing(18, after: header)

        let cardOne = makeCard([
            makeNameField(),
            makeSpeciesPopUpRow(),
            makeThemePullDownRow(),
            makeSizeRow(),
            makeTempRow(),
            makeAeratorRow(),
        ])
        contentStack.addArrangedSubview(cardOne)

        let cardTwo = makeCard([
            makeFishCountRow(),
            makeSetupRow(),
            makeNoteRow(),
        ])
        contentStack.addArrangedSubview(cardTwo)

        contentStack.addArrangedSubview(makeFooter())
    }

    // MARK: - 卡片與列

    private func makeCard(_ rows: [UIView]) -> UIView {
        let stack = UIStackView(arrangedSubviews: rows)
        stack.axis = .vertical
        stack.spacing = 18
        stack.alignment = .fill
        stack.isLayoutMarginsRelativeArrangement = true
        stack.layoutMargins = UIEdgeInsets(top: 18, left: 16, bottom: 18, right: 16)
        stack.backgroundColor = Theme.UI.surface
        stack.layer.cornerRadius = 24
        stack.layer.cornerCurve = .continuous
        stack.layer.borderWidth = 1
        stack.layer.borderColor = Theme.UI.hairline.cgColor
        stack.layer.shadowColor = UIColor.black.cgColor
        stack.layer.shadowOpacity = 0.28
        stack.layer.shadowRadius = 14
        stack.layer.shadowOffset = CGSize(width: 0, height: 8)
        return stack
    }

    private func captionLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 13, weight: .semibold)
        label.textColor = Theme.UI.textSecondary
        label.numberOfLines = 0
        return label
    }

    private func spacer() -> UIView {
        let view = UIView()
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return view
    }

    /// 標題在上、控制項在下的直立列。
    private func verticalRow(caption: String, control: UIView) -> UIStackView {
        let stack = UIStackView(arrangedSubviews: [captionLabel(caption), control])
        stack.axis = .vertical
        stack.spacing = 8
        stack.alignment = .fill
        return stack
    }

    /// 標題在上、控制項與輔助文字在下的直立列。
    private func verticalRow(caption: String, control: UIView, hint: UIView) -> UIStackView {
        let stack = UIStackView(arrangedSubviews: [captionLabel(caption), control, hint])
        stack.axis = .vertical
        stack.spacing = 8
        stack.alignment = .fill
        return stack
    }

    /// 標題在左、控制項在右的橫向列。
    private func horizontalRow(title: String, trailing: [UIView], spacing: CGFloat = 10) -> UIStackView {
        let label = UILabel()
        label.text = title
        label.font = .systemFont(ofSize: 15, weight: .semibold)
        label.textColor = Theme.UI.textPrimary
        label.numberOfLines = 0
        let stack = UIStackView(arrangedSubviews: [label, spacer()] + trailing)
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = spacing
        return stack
    }

    private func makePillConfiguration(title: String, trailingSymbol: String) -> UIButton.Configuration {
        var config = UIButton.Configuration.filled()
        config.title = title
        config.baseBackgroundColor = Theme.UI.field
        config.baseForegroundColor = Theme.UI.textPrimary
        config.cornerStyle = .large
        config.contentInsets = NSDirectionalEdgeInsets(top: 14, leading: 14, bottom: 14, trailing: 12)
        config.image = UIImage(systemName: trailingSymbol)
        config.imagePlacement = .trailing
        config.imagePadding = 8
        config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 11, weight: .bold)
        config.titleLineBreakMode = .byTruncatingTail
        return config
    }

    // MARK: 魚缸名稱（UITextField）

    private func makeNameField() -> UIView {
        tankNameField.placeholder = "例如：小藍的家"
        tankNameField.font = .systemFont(ofSize: 16, weight: .semibold)
        tankNameField.textColor = Theme.UI.textPrimary
        tankNameField.tintColor = Theme.UI.aqua
        tankNameField.backgroundColor = Theme.UI.field
        tankNameField.layer.cornerRadius = 14
        tankNameField.layer.cornerCurve = .continuous
        tankNameField.clearButtonMode = .whileEditing
        tankNameField.returnKeyType = .done
        tankNameField.autocorrectionType = .no
        tankNameField.autocapitalizationType = .none
        tankNameField.delegate = self
        tankNameField.accessibilityIdentifier = "uikit.tankNameField"
        tankNameField.accessibilityLabel = "魚缸名稱"
        tankNameField.heightAnchor.constraint(equalToConstant: 50).isActive = true

        let icon = UIImageView(image: UIImage(systemName: "tag.fill"))
        icon.tintColor = Theme.UI.aqua
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.widthAnchor.constraint(equalToConstant: 24).isActive = true
        tankNameField.leftView = icon
        tankNameField.leftViewMode = .always

        return verticalRow(caption: "魚缸名稱（最多 \(EcologyEngine.maxTankNameLength) 個字）", control: tankNameField)
    }

    // MARK: 魚種（Pop Up Button）

    private func makeSpeciesPopUpRow() -> UIView {
        var config = makePillConfiguration(title: "\(species.title)・\(species.tagline)", trailingSymbol: "chevron.up.chevron.down")
        speciesButton.configuration = config
        speciesButton.contentHorizontalAlignment = .fill
        speciesButton.showsMenuAsPrimaryAction = true
        // Pop Up Button：選取後按鈕標題會自動換成被選的選項。
        speciesButton.changesSelectionAsPrimaryAction = true
        speciesButton.accessibilityIdentifier = "uikit.speciesButton"
        speciesButton.accessibilityLabel = "魚種"
        rebuildSpeciesMenu()

        tempHintLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        tempHintLabel.textColor = Theme.UI.gold
        tempHintLabel.numberOfLines = 0
        refreshTempHint()

        return verticalRow(caption: "魚種（Pop Up Button）", control: speciesButton, hint: tempHintLabel)
    }

    private func rebuildSpeciesMenu() {
        let actions = FishSpecies.allCases.map { [weak self] item in
            UIAction(title: "\(item.title)・\(item.tagline)", state: item == self?.species ? .on : .off) { [weak self] _ in
                guard let self else { return }
                self.species = item
                self.updateSpeciesButtonTitle(item: item)
                SoundPlayer.shared.play(.tap)
                self.refreshTempHint()
                self.refreshEcology()
            }
        }
        speciesButton.menu = UIMenu(title: "選擇魚種", options: .singleSelection, children: actions)
    }

    private func updateSpeciesButtonTitle(item: FishSpecies) {
        var config = speciesButton.configuration ?? .filled()
        config.title = "\(item.title)・\(item.tagline)"
        speciesButton.configuration = config
        speciesButton.accessibilityValue = item.title
    }

    private func refreshTempHint() {
        tempHintLabel.text = "理想水溫 \(EcologyEngine.temperatureText(species.idealTemperature))・每尾佔 \(spaceText(species.spacePerFish)) 空間單位"
    }

    // MARK: 造景主題（Pull Down Button）

    private func makeThemePullDownRow() -> UIView {
        themeButton.configuration = makePillConfiguration(title: "", trailingSymbol: "chevron.down")
        themeButton.contentHorizontalAlignment = .fill
        themeButton.showsMenuAsPrimaryAction = true
        themeButton.changesSelectionAsPrimaryAction = false
        themeButton.accessibilityIdentifier = "uikit.themeButton"
        themeButton.accessibilityLabel = "造景主題"
        rebuildThemeMenu()
        updateThemeButtonTitle()
        return verticalRow(caption: "造景主題（Pull Down Button）", control: themeButton, hint: captionLabel("自然草原／日式枯山水／沉船秘境／霓虹礁岩（只影響造景與水草顏色，不影響分數）。"))
    }

    private func rebuildThemeMenu() {
        let actions = AquariumTheme.allCases.map { [weak self] item in
            UIAction(title: "\(item.title)・\(item.tagline)", state: item == self?.theme ? .on : .off) { [weak self] _ in
                self?.selectTheme(item)
            }
        }
        themeButton.menu = UIMenu(title: "選擇造景主題", options: .singleSelection, children: actions)
    }

    private func updateThemeButtonTitle() {
        var config = themeButton.configuration ?? .filled()
        config.title = "\(theme.title)・\(theme.tagline.prefix(6))…"
        themeButton.configuration = config
        themeButton.accessibilityValue = theme.title
    }

    private func selectTheme(_ item: AquariumTheme) {
        theme = item
        SoundPlayer.shared.play(.tap)
        rebuildThemeMenu()
        updateThemeButtonTitle()
        refreshEcology()
    }

    // MARK: 魚缸尺寸（UISegmentedControl）

    private func makeSizeRow() -> UIView {
        sizeControl.selectedSegmentIndex = TankSize.allCases.firstIndex(of: .medium) ?? 1
        sizeControl.backgroundColor = Theme.UI.field
        sizeControl.selectedSegmentTintColor = Theme.UI.aqua
        sizeControl.setTitleTextAttributes(
            [.foregroundColor: Theme.UI.background, .font: UIFont.systemFont(ofSize: 14, weight: .bold)],
            for: .selected
        )
        sizeControl.setTitleTextAttributes(
            [.foregroundColor: Theme.UI.textSecondary, .font: UIFont.systemFont(ofSize: 14, weight: .semibold)],
            for: .normal
        )
        sizeControl.addTarget(self, action: #selector(sizeChanged), for: .valueChanged)
        sizeControl.accessibilityIdentifier = "uikit.sizeControl"
        sizeControl.heightAnchor.constraint(equalToConstant: 40).isActive = true

        fishHintLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        fishHintLabel.numberOfLines = 0

        return verticalRow(caption: "魚缸尺寸（UISegmentedControl）", control: sizeControl)
    }

    @objc private func sizeChanged() {
        SoundPlayer.shared.play(.tick)
        refreshEcology()
    }

    // MARK: 水溫（UISlider）

    private func makeTempRow() -> UIView {
        tempSlider.minimumValue = Float(EcologyEngine.minTemperature)
        tempSlider.maximumValue = Float(EcologyEngine.maxTemperature)
        tempSlider.value = 26.0
        tempSlider.minimumTrackTintColor = Theme.UI.coral
        tempSlider.maximumTrackTintColor = Theme.UI.field
        tempSlider.accessibilityIdentifier = "uikit.tempSlider"
        tempSlider.accessibilityLabel = "水溫"
        tempSlider.addTarget(self, action: #selector(tempChanged), for: .valueChanged)
        for event in [UIControl.Event.touchUpInside, .touchUpOutside, .touchCancel] {
            tempSlider.addTarget(self, action: #selector(tempSnapped), for: event)
        }

        tempValueLabel.font = .systemFont(ofSize: 17, weight: .heavy)
        tempValueLabel.textColor = Theme.UI.coral
        tempValueLabel.textAlignment = .right
        tempValueLabel.setContentHuggingPriority(.required, for: .horizontal)
        tempValueLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        refreshTempValueLabel()

        let header = horizontalRow(title: "水溫（UISlider）", trailing: [tempValueLabel])
        let hint = captionLabel("每格 0.5°C，範圍 18–30°C；偏離理想水溫越多，舒適度扣越多。")
        let stack = UIStackView(arrangedSubviews: [header, tempSlider, hint])
        stack.axis = .vertical
        stack.spacing = 10
        return stack
    }

    @objc private func tempChanged() {
        refreshTempValueLabel()
    }

    @objc private func tempSnapped() {
        let snapped = Float(EcologyEngine.clampedTemperature(Double(tempSlider.value)))
        tempSlider.setValue(snapped, animated: false)
        refreshTempValueLabel()
        SoundPlayer.shared.play(.tick)
        refreshEcology()
    }

    private func refreshTempValueLabel() {
        let text = EcologyEngine.temperatureText(EcologyEngine.clampedTemperature(Double(tempSlider.value)))
        tempValueLabel.text = text
        tempSlider.accessibilityValue = text
    }

    // MARK: 打氣石（UISwitch）

    private func makeAeratorRow() -> UIView {
        aeratorSwitch.onTintColor = Theme.UI.aqua
        aeratorSwitch.setOn(true, animated: false)
        aeratorSwitch.addTarget(self, action: #selector(aeratorChanged), for: .valueChanged)
        aeratorSwitch.accessibilityIdentifier = "uikit.aeratorSwitch"
        aeratorSwitch.accessibilityLabel = "打氣石"

        let row = horizontalRow(title: "打氣石（UISwitch，氧氣 +\(EcologyEngine.aeratorOxygenBonus)）", trailing: [aeratorSwitch])
        let hint = captionLabel("打開後魚缸會冒氣泡；過濾器與水草在快速開缸時預設開啟。")
        let stack = UIStackView(arrangedSubviews: [row, hint])
        stack.axis = .vertical
        stack.spacing = 6
        return stack
    }

    @objc private func aeratorChanged() {
        SoundPlayer.shared.play(.toggle)
        refreshEcology()
    }

    // MARK: 魚隻數量（UIStepper）

    private func makeFishCountRow() -> UIView {
        fishCountStepper.minimumValue = Double(EcologyEngine.minFishCount)
        fishCountStepper.maximumValue = Double(EcologyEngine.maxFishCount)
        fishCountStepper.stepValue = 1
        fishCountStepper.value = 8
        fishCountStepper.addTarget(self, action: #selector(fishCountChanged), for: .valueChanged)
        fishCountStepper.accessibilityIdentifier = "uikit.fishCountStepper"
        fishCountStepper.accessibilityLabel = "魚隻數量"

        fishCountLabel.font = .monospacedDigitSystemFont(ofSize: 18, weight: .heavy)
        fishCountLabel.textColor = Theme.UI.gold
        fishCountLabel.text = "8 尾"
        fishCountLabel.setContentHuggingPriority(.required, for: .horizontal)
        fishCountLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        let row = horizontalRow(title: "魚隻數量（UIStepper）", trailing: [fishCountLabel, fishCountStepper])
        let stack = UIStackView(arrangedSubviews: [row, fishHintLabel])
        stack.axis = .vertical
        stack.spacing = 8
        return stack
    }

    @objc private func fishCountChanged() {
        fishCountLabel.text = "\(Int(fishCountStepper.value)) 尾"
        SoundPlayer.shared.play(.tick)
        refreshEcology()
    }

    // MARK: 開缸日（UIDatePicker）

    private func makeSetupRow() -> UIView {
        let now = Date()
        setupPicker.datePickerMode = .dateAndTime
        setupPicker.preferredDatePickerStyle = .compact
        setupPicker.locale = Locale(identifier: "zh_TW")
        setupPicker.minimumDate = now.addingTimeInterval(EcologyEngine.minLeadTime)
        setupPicker.maximumDate = now.addingTimeInterval(EcologyEngine.maxLeadTime)
        setupPicker.date = now.addingTimeInterval(2 * 60 * 60)
        setupPicker.tintColor = Theme.UI.aqua
        setupPicker.overrideUserInterfaceStyle = .dark
        setupPicker.addTarget(self, action: #selector(setupChanged), for: .valueChanged)
        setupPicker.accessibilityIdentifier = "uikit.setupPicker"
        setupPicker.accessibilityLabel = "開缸日"
        setupPicker.setContentHuggingPriority(.required, for: .horizontal)
        setupPicker.setContentCompressionResistancePriority(.required, for: .horizontal)

        // 日期＋時間的 compact picker 比較寬，所以標題放上面、picker 自己一列靠左。
        let pickerRow = UIStackView(arrangedSubviews: [setupPicker, spacer()])
        pickerRow.axis = .horizontal
        pickerRow.alignment = .center
        pickerRow.spacing = 8

        return verticalRow(
            caption: "開缸日（UIDatePicker）",
            control: pickerRow,
            hint: captionLabel("最早可選 1 小時後，最晚可選 30 天內。")
        )
    }

    @objc private func setupChanged() {
        // 開缸日只影響驗證，不打亂正在輸入的內容。
    }

    // MARK: 照顧備註（UITextView）

    private func makeNoteRow() -> UIView {
        let container = UIView()
        container.backgroundColor = Theme.UI.field
        container.layer.cornerRadius = 14
        container.layer.cornerCurve = .continuous
        container.layer.borderWidth = 1
        container.layer.borderColor = Theme.UI.hairline.cgColor

        noteView.translatesAutoresizingMaskIntoConstraints = false
        noteView.backgroundColor = .clear
        noteView.font = .systemFont(ofSize: 15, weight: .regular)
        noteView.textColor = Theme.UI.textPrimary
        noteView.tintColor = Theme.UI.aqua
        noteView.delegate = self
        noteView.textContainerInset = UIEdgeInsets(top: 12, left: 9, bottom: 10, right: 9)
        noteView.accessibilityIdentifier = "uikit.noteView"
        noteView.accessibilityLabel = "照顧備註"
        container.addSubview(noteView)

        notePlaceholderLabel.translatesAutoresizingMaskIntoConstraints = false
        notePlaceholderLabel.text = "例如：三天換一次水、飼料一天兩次…"
        notePlaceholderLabel.font = .systemFont(ofSize: 15, weight: .regular)
        notePlaceholderLabel.textColor = Theme.UI.textSecondary.withAlphaComponent(0.6)
        notePlaceholderLabel.numberOfLines = 0
        notePlaceholderLabel.isUserInteractionEnabled = false
        container.addSubview(notePlaceholderLabel)

        NSLayoutConstraint.activate([
            noteView.topAnchor.constraint(equalTo: container.topAnchor),
            noteView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            noteView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            noteView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            noteView.heightAnchor.constraint(equalToConstant: 96),

            notePlaceholderLabel.topAnchor.constraint(equalTo: container.topAnchor, constant: 12),
            notePlaceholderLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 14),
            notePlaceholderLabel.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -12),
        ])

        noteCounterLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        noteCounterLabel.textColor = Theme.UI.textSecondary
        noteCounterLabel.textAlignment = .right
        noteCounterLabel.text = "0/\(EcologyEngine.maxNoteLength)"
        noteCounterLabel.setContentHuggingPriority(.required, for: .horizontal)

        let header = horizontalRow(title: "照顧備註（UITextView）", trailing: [noteCounterLabel])
        let stack = UIStackView(arrangedSubviews: [header, container])
        stack.axis = .vertical
        stack.spacing = 8
        return stack
    }

    // MARK: 底部（UIButton + 生態預估）

    private func makeFooter() -> UIView {
        ecoLabel.font = .monospacedDigitSystemFont(ofSize: 26, weight: .heavy)
        ecoLabel.textColor = Theme.UI.gold
        ecoLabel.textAlignment = .right
        ecoLabel.text = "0 分"
        ecoLabel.adjustsFontSizeToFitWidth = true
        ecoLabel.minimumScaleFactor = 0.6

        let ecoCaption = UILabel()
        ecoCaption.text = "生態預估"
        ecoCaption.font = .systemFont(ofSize: 15, weight: .bold)
        ecoCaption.textColor = Theme.UI.textSecondary

        let ecoRow = UIStackView(arrangedSubviews: [ecoCaption, spacer(), ecoLabel])
        ecoRow.axis = .horizontal
        ecoRow.alignment = .firstBaseline
        ecoRow.spacing = 8

        ecoDetailLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        ecoDetailLabel.textColor = Theme.UI.textSecondary
        ecoDetailLabel.numberOfLines = 0
        ecoDetailLabel.textAlignment = .right

        ecoHintLabel.font = .systemFont(ofSize: 13, weight: .bold)
        ecoHintLabel.textColor = Theme.UI.aqua
        ecoHintLabel.numberOfLines = 0

        let ecoCard = UIStackView(arrangedSubviews: [ecoRow, ecoDetailLabel, ecoHintLabel])
        ecoCard.axis = .vertical
        ecoCard.spacing = 5
        ecoCard.isLayoutMarginsRelativeArrangement = true
        ecoCard.layoutMargins = UIEdgeInsets(top: 12, left: 14, bottom: 12, right: 14)
        ecoCard.backgroundColor = Theme.UI.surface
        ecoCard.layer.cornerRadius = 18
        ecoCard.layer.cornerCurve = .continuous
        ecoCard.layer.borderWidth = 1
        ecoCard.layer.borderColor = Theme.UI.hairline.cgColor

        var config = UIButton.Configuration.filled()
        config.title = "開缸"
        config.image = UIImage(systemName: "sparkles")
        config.imagePadding = 8
        config.baseBackgroundColor = Theme.UI.aqua
        config.baseForegroundColor = Theme.UI.background
        config.cornerStyle = .capsule
        config.contentInsets = NSDirectionalEdgeInsets(top: 16, leading: 20, bottom: 16, trailing: 20)
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = .systemFont(ofSize: 17, weight: .heavy)
            return outgoing
        }
        openButton.configuration = config
        openButton.addTarget(self, action: #selector(submitTapped), for: .primaryActionTriggered)
        openButton.accessibilityIdentifier = "uikit.openButton"

        let footer = UIStackView(arrangedSubviews: [ecoCard, openButton])
        footer.axis = .vertical
        footer.spacing = 10
        return footer
    }

    // MARK: - 草稿與生態預估

    private func makeDraft() -> AquariumDraft {
        var draft = AquariumDraft()
        draft.tankName = tankNameField.text ?? ""
        draft.tankSize = selectedSize
        draft.species = species
        draft.fishCount = Int(fishCountStepper.value)
        draft.theme = theme
        draft.waterTemperature = EcologyEngine.clampedTemperature(Double(tempSlider.value))
        draft.lightBrightness = 80
        draft.ledTint = .aqua
        draft.aerator = aeratorSwitch.isOn
        draft.filter = true
        draft.livePlants = true
        draft.heater = false
        draft.setupDate = setupPicker.date
        draft.maintenanceDates = []
        draft.note = noteView.text ?? ""
        draft.backdropPhotoData = nil
        return draft
    }

    private func refreshEcology() {
        let draft = makeDraft()
        let report = EcologyEngine.report(for: draft)

        ecoLabel.text = "\(report.score) 分 \(EcologyEngine.starText(report.stars))"
        ecoLabel.textColor = report.isBalanced && report.stars >= 3 ? Theme.UI.gold : (report.isBalanced ? Theme.UI.gold : Theme.UI.danger)
        ecoDetailLabel.text = AquariumSummary.metersText(for: report)

        if report.isBalanced {
            ecoHintLabel.text = report.stars == 3 ? "太完美了！三星魚缸，直接開缸吧。" : "三項都過關，可以開缸！\(EcologyEngine.threeStarTips(for: report).joined(separator: "；"))"
            ecoHintLabel.textColor = Theme.UI.aqua
        } else {
            let names = report.problems.map { "\($0.title) \(report.value(for: $0))" }.joined(separator: "、")
            ecoHintLabel.text = "還差：\(names)（三項都要 ≥ \(EcologyEngine.passThreshold) 才能開缸）"
            ecoHintLabel.textColor = Theme.UI.danger
        }

        let overstocked = draft.fishCount > report.maxFishCount
        if overstocked {
            fishHintLabel.text = "⚠️ \(draft.tankSize.title)最多只能養 \(report.maxFishCount) 尾\(draft.species.title)，目前多出 \(draft.fishCount - report.maxFishCount) 尾。"
            fishHintLabel.textColor = Theme.UI.danger
        } else {
            fishHintLabel.text = "\(draft.tankSize.title)最多可養 \(report.maxFishCount) 尾\(draft.species.title)，目前空間使用 \(EcologyEngine.percentText(report.loadRatio))。"
            fishHintLabel.textColor = Theme.UI.textSecondary
        }
    }

    private func spaceText(_ value: Double) -> String {
        value == value.rounded() ? String(format: "%.0f", value) : String(format: "%.1f", value)
    }

    // MARK: - 動作

    @objc private func submitTapped() {
        view.endEditing(true)
        let draft = makeDraft()
        let report = EcologyEngine.report(for: draft)

        if let issue = AquariumValidator.validate(draft, now: Date()) {
            SoundPlayer.shared.play(.error)
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            presentAlert(
                title: issue.title,
                message: AquariumValidator.message(for: issue, draft: draft, report: report),
                actions: [UIAlertAction(title: "好，我來改", style: .default)]
            )
            return
        }

        SoundPlayer.shared.play(.tap)
        let confirm = UIAlertController(
            title: "確定要開缸嗎？",
            message: AquariumSummary.confirmationMessage(for: draft, report: report),
            preferredStyle: .alert
        )
        confirm.addAction(UIAlertAction(title: "再看看", style: .cancel))
        confirm.addAction(UIAlertAction(title: "確認開缸", style: .default) { [weak self] _ in
            self?.placeOrder(draft: draft, report: report)
        })
        present(confirm, animated: true)
    }

    private func placeOrder(draft: AquariumDraft, report: EcologyReport) {
        let record = AquariumRecord(draft: draft, report: report)
        let tanks = store.add(record)
        SoundPlayer.shared.play(.success)
        UINotificationFeedbackGenerator().notificationOccurred(.success)

        let done = UIAlertController(
            title: "開缸成功！🎉",
            message: AquariumSummary.successMessage(for: record, tanks: tanks),
            preferredStyle: .alert
        )
        done.addAction(UIAlertAction(title: "太期待了", style: .default))
        done.addAction(UIAlertAction(title: "再造一缸", style: .default) { [weak self] _ in
            self?.resetForm()
        })
        present(done, animated: true)
    }

    private func resetForm() {
        tankNameField.text = ""
        species = .guppy
        speciesButton.changesSelectionAsPrimaryAction = false
        rebuildSpeciesMenu()
        updateSpeciesButtonTitle(item: species)
        speciesButton.changesSelectionAsPrimaryAction = true
        refreshTempHint()

        theme = .meadow
        rebuildThemeMenu()
        updateThemeButtonTitle()

        sizeControl.selectedSegmentIndex = TankSize.allCases.firstIndex(of: .medium) ?? 1
        tempSlider.setValue(26.0, animated: false)
        refreshTempValueLabel()
        aeratorSwitch.setOn(true, animated: false)
        fishCountStepper.value = 8
        fishCountLabel.text = "8 尾"

        let now = Date()
        setupPicker.minimumDate = now.addingTimeInterval(EcologyEngine.minLeadTime)
        setupPicker.maximumDate = now.addingTimeInterval(EcologyEngine.maxLeadTime)
        setupPicker.date = now.addingTimeInterval(2 * 60 * 60)

        noteView.text = ""
        notePlaceholderLabel.isHidden = false
        noteCounterLabel.text = "0/\(EcologyEngine.maxNoteLength)"
        refreshEcology()
    }

    private func presentAlert(title: String, message: String, actions: [UIAlertAction]) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        actions.forEach(alert.addAction)
        present(alert, animated: true)
    }
}

// MARK: - UITextFieldDelegate

extension UIKitAquariumViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        // 中文輸入法還在選字時不要干擾。
        if textField.markedTextRange != nil {
            return true
        }
        let current = (textField.text ?? "") as NSString
        let proposed = current.replacingCharacters(in: range, with: string)
        return proposed.count <= EcologyEngine.maxTankNameLength
    }
}

// MARK: - UITextViewDelegate

extension UIKitAquariumViewController: UITextViewDelegate {
    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        // 中文輸入法還在選字時不要干擾。
        if textView.markedTextRange != nil {
            return true
        }
        let current = (textView.text ?? "") as NSString
        let proposed = current.replacingCharacters(in: range, with: text)
        return proposed.count <= EcologyEngine.maxNoteLength
    }

    func textViewDidChange(_ textView: UITextView) {
        notePlaceholderLabel.isHidden = !textView.text.isEmpty
        noteCounterLabel.text = "\(min(textView.text.count, EcologyEngine.maxNoteLength))/\(EcologyEngine.maxNoteLength)"
    }
}
