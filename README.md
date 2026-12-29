# AquaLab｜水族造景實驗室

> 對應「彼得潘的 999 道 SwiftUI / UIKit / Flutter / Jetpack Compose App 謎題」**#233 結合各種輸入元件 & 顯示 alert 的 SwiftUI / UIKit / Flutter App**。
> 題目要求：用 SwiftUI / UIKit / Flutter 開發一個結合各種輸入元件和顯示 alert 的 App，**使用的輸入元件愈多愈好**。

AquaLab 是一個**會動的魚缸設計遊戲**：挑魚缸尺寸、魚種與造景主題，放魚、調水溫、開設備、選 LED 顏色、貼背景照片、排換水日——正中央的魚缸會**真的游魚、冒氣泡、搖水草、透光線**。沒有價錢、沒有卡片，改成「**魚缸健檢**」：氧氣、水質、舒適度三條 0–100 的即時指標，**三條都 ≥ 70 才能創建魚缸**，創建魚缸後依平均分與空間使用率給 ★–★★★。創建魚缸後還可以「餵食」「換水」跟魚互動，最後收藏到「我的水族館」。

App 分成兩個分頁：

- **造景**：SwiftUI 主流程，把題目列出的 **12 種 SwiftUI 輸入元件**全部放進同一條動線。
- **快速創建魚缸**：同一份魚缸／魚種／主題清單與生態引擎，改用純 UIKit（`UIViewController` + 手寫 Auto Layout）做出第二條表單，涵蓋題目列出的 **11 種 UIKit 輸入元件**。

## 畫面截圖

以下為 iPhone 18 Pro 模擬器（iOS 27.3）的實際截圖，放在 `docs/screenshots/`：

| 首頁：預設的即時魚缸 | 範例「小藍的家」：87 分 ★★☆ | 範例「枯山水・靜」：91 分 ★★★ |
|---|---|---|
| <img src="docs/screenshots/01-home.png" width="240"> | <img src="docs/screenshots/02-reef.png" width="240"> | <img src="docs/screenshots/03-zen.png" width="240"> |

| 霓虹礁岩（粉紅 LED＋小丑魚） | 魚缸與居民（Picker×3＋Stepper） | 環境與設備（Slider×2＋Toggle×4） |
|---|---|---|
| <img src="docs/screenshots/04-neon.png" width="240"> | <img src="docs/screenshots/05-residents.png" width="240"> | <img src="docs/screenshots/06-environment.png" width="240"> |

| LED 顏色（ColorPicker）與背景照片（PhotoPicker） | 創建魚缸日（DatePicker）＋換水日（MultiDatePicker） | 魚缸健檢：三條指標與三星提示 |
|---|---|---|
| <img src="docs/screenshots/07-light.png" width="240"> | <img src="docs/screenshots/08-schedule.png" width="240"> | <img src="docs/screenshots/09-health.png" width="240"> |

| 餵食互動：飼料落下、魚群搶食 | 氧氣不足的教練建議 alert | 魚太多的容量 alert |
|---|---|---|
| <img src="docs/screenshots/10-feed.png" width="240"> | <img src="docs/screenshots/11-unbalanced-alert.png" width="240"> | <img src="docs/screenshots/12-overstocked-alert.png" width="240"> |

| 創建魚缸前確認 alert | 創建魚缸成功 alert（三星） | 快速創建魚缸（純 UIKit 表單） |
|---|---|---|
| <img src="docs/screenshots/13-confirm-alert.png" width="240"> | <img src="docs/screenshots/14-success-alert.png" width="240"> | <img src="docs/screenshots/15-uikit-form.png" width="240"> |

| UIKit 的 UIAlertController | UIKit 的教練建議 alert | UIKit 表單下半部（Stepper／DatePicker／TextView／Button） |
|---|---|---|
| <img src="docs/screenshots/16-uikit-confirm.png" width="240"> | <img src="docs/screenshots/17-uikit-unbalanced.png" width="240"> | <img src="docs/screenshots/18-uikit-bottom.png" width="240"> |

| 我的水族館（縮小版魚缸＋統計） | 輸入元件一覽（12 / 12 + 11 / 11） |
|---|---|
| <img src="docs/screenshots/19-collection.png" width="240"> | <img src="docs/screenshots/20-checklist.png" width="240"> |

## 題目要求對照

App 右上角的「元件一覽」按鈕（`ComponentChecklistView`）也會列出同一份清單；單元測試 `AquariumCatalogTests` 會檢查清單是否完整涵蓋題目列出的每個元件。

### SwiftUI 元件（造景分頁）— 12 / 12

| 題目元件 | 在 AquaLab 的用途 |
|---|---|
| `TextField` | 「魚缸名稱」（最多 14 字），會出現在魚缸健檢、分享文字與「我的水族館」 |
| `Slider` | 水溫 18–30°C（每格 0.5°C，影響舒適度）與 LED 燈光亮度 20–100%（每格 10%，讓魚缸忽明忽暗） |
| `Toggle`（Switch） | 打氣石（氧氣 +24、冒氣泡）、過濾器（水質 +24、氧氣 +14）、水草（氧氣 +10／水質 +12、會搖擺）、加熱棒（舒適度 +6、會發光） |
| `Picker` | 魚缸尺寸（`.segmented`：小型缸／中型缸／大型缸）、魚種（`.menu`：5 種）、造景主題（`.menu`：自然草原／日式枯山水／沉船秘境／霓虹礁岩） |
| `DatePicker` | 創建魚缸日與時間（1 小時後～30 天內），另有「今晚 8 點／明天 10:00／3 天後 10:00」快選 |
| `MultiDatePicker` | 「換水／保養日」：在日曆上勾今天起 30 天內要換水的日子（最多 7 天），摘要與水族館都會列出照顧行程 |
| `Stepper` | 魚隻數量 1–24 尾；**超過魚缸容量時卡片先提醒，按「創建魚缸」再由 alert 擋下** |
| `TextEditor` | 照顧備註，最多 100 個字並顯示字數 |
| `contextMenu` | 長按魚缸或魚缸健檢：複製造景清單、隨機造景（保證合格）、清空重設 |
| `alert` | 魚太多、水質／氧氣／舒適度未達 70（附教練建議）、名稱或日期不合格、創建魚缸確認、創建魚缸成功（含星等）、餵太多的提醒 |
| `PhotoPicker` | `PhotosPicker` 從相簿挑一張背景照片貼在魚缸玻璃後面（可換一張或移除），縮成 256 px 並存進水族館 |
| `ColorPicker` | LED 燈光顏色：整缸水色、光暈、光線與霓虹礁岩的珊瑚都會跟著這個顏色發光 |

### UIKit 元件（快速創建魚缸分頁）— 11 / 11

| 題目元件 | 在 AquaLab 的用途 |
|---|---|
| `UIButton` | 「創建魚缸」主要按鈕（`UIButton.Configuration`），以及 alert 裡的「再造一缸」重設流程 |
| `UITextField` | 魚缸名稱輸入（最多 14 字），深海藍圓角外框、左側圖示、清除按鈕與完成鍵 |
| `UISlider` | 水溫滑桿 18–30°C，拖曳時即時顯示，放開後自動對齊 0.5°C |
| `UISwitch` | 打氣石開關（氧氣 +24）；切換後下方「生態預估」分數、星等與提示即時更新 |
| `UISegmentedControl` | 魚缸尺寸：小型缸／中型缸／大型缸，選取色為水藍 |
| `UIDatePicker` | 創建魚缸日與時間（`.compact` 樣式），最早 1 小時後、最晚 30 天內 |
| `UITextView` | 照顧備註，含 placeholder、字數計數與 100 字上限 |
| `UIStepper` | 魚隻數量 1–24 尾，旁邊同步顯示尾數與容量提示 |
| `UIAlertController` | 魚太多、水質／氧氣／舒適度不足（附教練建議）、創建魚缸確認、創建魚缸成功 |
| `Pull Down Button` | 造景主題選單：`UIButton` + `UIMenu`，選完手動更新按鈕標題 |
| `Pop Up Button` | 魚種選單：`UIButton` + `UIMenu` + `changesSelectionAsPrimaryAction = true`，選取後按鈕標題自動同步 |

UIKit 分頁的畫面完全由 `UIKitAquariumViewController` 以程式碼建立（`UIStackView` + Auto Layout + `keyboardLayoutGuide`），只有外層用 `UIViewControllerRepresentable` 嵌進 `TabView`。

## 玩法與規則

### 造景流程

1. **魚缸名稱**：`TextField`（最多 14 字）。
2. **魚缸與居民**：`Picker` 選魚缸尺寸、魚種（孔雀魚、日光燈、金魚、小丑魚、清潔蝦）與造景主題（自然草原、日式枯山水、沉船秘境、霓虹礁岩），`Stepper` 加魚。
3. **環境與設備**：`Slider` 調水溫與 LED 亮度，`Toggle` 開關打氣石、過濾器、水草、加熱棒。
4. **LED 顏色與背景照片**：`ColorPicker` 調 LED 燈色（預設水藍），`PhotosPicker` 選背景照片（預設無，範例「枯山水」「霓虹礁岩」用了內建的黃昏插畫當背景）。
5. **創建魚缸日與換水日**：`DatePicker` 選創建魚缸時間，`MultiDatePicker` 勾換水日（最多 7 天）。
6. **照顧備註**：`TextEditor`（最多 100 字）。
7. **魚缸健檢**：三條指標＋平均分＋星等＋容量資訊＋教練建議／三星提示。
8. **創建魚缸**：驗證失敗 → 提醒 alert；通過 → 確認 alert → 成功 alert，並收藏進「我的水族館」。
9. **互動**：魚缸下方「餵食」讓飼料落下、魚群游過來搶食、冒出愛心、飽足度 +20%；飽足度 100% 再餵 → alert「吃太飽了！」；「換水」把飽足度歸零並灑出閃亮水花。
10. **隨機造景**：長按魚缸或健檢 → 「隨機造景」由 `ScapeRandomizer` 骰出尺寸、魚種、主題、魚隻數（容量 30%–85%）、水溫（理想值 ±0.5°C）、亮度與 LED 顏色，並自動開好打氣石、過濾器、水草——**保證骰出可以直接創建魚缸的魚缸**。

### 生態平衡公式（`EcologyEngine`）

三項指標都夾在 0–100，**門檻 70**。沒有價錢、沒有預算，全部是模擬數字。

```
氧氣   = 38 + 缸體緩衝(小 0／中 6／大 12) + 打氣石 24 + 過濾器 14 + 水草 10 + 清潔蝦 8
         − 魚隻數 × 魚種耗氧
水質   = 42 + 缸體緩衝(小 0／中 4／大 8) + 過濾器 24 + 水草 12 + 清潔蝦 16
         − 魚隻數 × 魚種污染
舒適度 = 水溫分 × 0.7 + 空間分 × 0.3 + 加熱棒 6 + 水草 4
         水溫分 = max(0, 100 − |水溫 − 魚種理想水溫| × 18)
         空間分 = 使用率 ≤ 0.75 → 100；0.75–1.0 線性降到 70；> 1.0 再往下扣
平均分 = 三項平均（四捨五入）
星等   = 三項都 ≥ 70 才開始給星：平均 ≥ 88 且使用率 ≤ 0.75 → ★★★；平均 ≥ 78 → ★★☆；其餘 ★☆☆
```

| 魚種 | 每尾空間 | 耗氧 | 污染 | 理想水溫 | 特性 |
|---|---|---|---|---|---|
| 孔雀魚 | 1.0 | 1.0 | 0.6 | 26.0°C | 溫和好養，入門首選 |
| 日光燈 | 1.0 | 1.25 | 0.6 | 25.0°C | 群游時像水裡的一道光 |
| 金魚 | 2.0 | 2.0 | 1.25 | 20.0°C | 優雅但吃多拉多，需要大空間與涼一點的水 |
| 小丑魚 | 1.5 | 1.5 | 1.0 | 26.5°C | 喜歡溫暖的水 |
| 清潔蝦 | 0.5 | 0.5 | 0.25 | 25.5°C | 自帶水質 +16、氧氣 +8 的清潔小幫手 |

- **容量**：魚缸容量 6／12／24 空間單位；魚隻數 × 每尾空間 > 容量就是「魚太多」。圖鑑：小缸最多 6 尾孔雀魚或 3 尾金魚；大缸最多 24 尾孔雀魚、12 尾金魚、16 尾小丑魚。
- **預設值**：中型缸、孔雀魚 8 尾、自然草原、26°C、80%、打氣石＋過濾器＋水草 → 氧氣 84、水質 77、舒適度 100 → **87 分 ★★☆**，可以創建魚缸，但少養兩隻（6 尾）就變 88 分 ★★★：故意留一點「再調一下」的空間。
- **教練建議**（`EcologyEngine.tips`）：哪條指標沒過，就針對「現在沒開的設備、魚隻數、水溫、魚缸大小」給具體建議，例如「打開「打氣石」：氧氣 +24，魚缸裡還會冒出氣泡」「把水溫調到 26.0°C：這是孔雀魚最舒服的溫度」「換成清潔蝦：自帶水質 +16，或減少魚隻」。
- **三星提示**（`threeStarTips`）：三項都過了但只有 2★ 時，告訴你還差「空間使用率 ≤ 75%」還是「平均分 ≥ 88」。
- **驗證順序**（`AquariumValidator`）：魚缸名稱 → 魚隻數（至少 1 尾）→ 容量（魚太多，會算出最多能養幾尾）→ 生態平衡（列出沒過的指標＋教練建議）→ 創建魚缸日（1 小時後～30 天內）→ 換水日（30 天內）→ 備註長度（100 字）。

### 魚缸是怎麼畫的（`TankView`）

魚缸不是 GIF、也不是圖片，而是 **SwiftUI `Canvas` + `TimelineView`** 以 30 fps 即時畫出來的：

- **水體**：依 LED 顏色與亮度混合的水色漸層、3 道緩慢漂移的光線、頂部 LED 光暈、玻璃反光條。
- **背景照片**：`PhotosPicker` 選的照片以 aspect-fill 畫在玻璃後面，再蓋一層半透明水色。
- **造景**：四種主題各有不同的底砂顏色、石組／白沙波紋／沉船殘骸／發光珊瑚與小石子。
- **水草**：10 片葉子各有自己的相位，以 `sin` 搖擺，葉脈與漸層用 `Path` 填色。
- **魚**：5 種魚各有不同的身體比例、花紋與顏色（孔雀魚斑點＋藍綠尾、日光燈發光條、金魚圓身大尾、小丑魚白條紋、清潔蝦彎身＋觸鬚）；每尾魚沿著自己的利薩茹曲線游動，面向游動方向；餵食時 5.5 秒內會一起游向飼料、開心地冒出愛心。
- **氣泡**：打開打氣石才有，從底部的打氣石源源不絕往上冒。
- **飼料**：7 顆飼料由水面落下、沉在底砂上，4.5 秒後淡出。
- **設備**：過濾器（右上過濾盒＋細小水流）、加熱棒（左下發光燈管）只在打開時出現。
- **縮圖**：`animated: false` 時同一套程式只畫一個靜態畫面，給「我的水族館」列表使用。

### 我的水族館（`AquariumCollectionView`）

- 「水族館履歷」統計卡：已創建魚缸座數、共養魚隻數、三星魚缸數。
- 每座魚缸是縮小版靜態魚缸＋名稱、尺寸／主題、魚種 × 數量、空間使用率、創建魚缸日、換水日、星等與分數；長按可拆掉，右上「清空」有 `confirmationDialog` 二次確認（最多保留 30 座，`UserDefaults` 持久化）。
- 空狀態有魚圖示與「去造景」按鈕。

### 設計與配色

深海午夜色系：近黑藍綠底色（`#031018` → `#0B3340` 漸層）、深海卡片（`#0E2B37`）、水藍（`#3DDCC8`）與金橘（`#FFD166`／`#FF8A65`）點綴；固定深色模式，讓 alert、日曆、鍵盤等系統元件與自訂配色一致。

主畫面上只保留標題、數值與狀態，不顯示元件名稱（例如「Pop Up Button」「UISlider」）或一行式的說明文字；每個控制項是什麼、怎麼操作，靠本身的圖示、標題與即時回饋表達。完整列出「哪個元件用在哪裡」的說明集中在右上角的「輸入元件一覽」sheet（`ComponentChecklistView`），不佔用主畫面。

## 開啟與執行

需求：Xcode 15 以上、iOS 17 以上、Swift 5.9 以上；純 SwiftUI + UIKit，**沒有任何第三方套件**。

```bash
open AquaLab.xcodeproj
```

選 `AquaLab` scheme 與任一 iPhone 模擬器後執行（⌘R）。專案已設定自動簽章與 `GENERATE_INFOPLIST_FILE`，不需另外填 Team 就能在模擬器跑。

### 重新產生 Xcode 專案

`AquaLab.xcodeproj/project.pbxproj` 是由 `Tools/gen_xcodeproj.py` 產生的（新增或搬移檔案後可重新執行）：

```bash
python3 Tools/gen_xcodeproj.py
```

若你安裝了 [XcodeGen](https://github.com/yonaskolb/XcodeGen)，也可以改用 `project.yml`：

```bash
xcodegen generate --spec project.yml
```

### 重新產生圖示與背景插畫

```bash
python3 Tools/make_artwork.py
```

## 測試

```bash
xcodebuild test -project AquaLab.xcodeproj -scheme AquaLab \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

（`name=` 換成你機器上可用的模擬器名稱即可。）

`AquaLabTests/` 涵蓋 7 個測試檔、**92 個測試**（在 iPhone 18 Pro 模擬器上全數通過）：

- `EcologyEngineTests`（24）：預設缸 87 分 ★★☆、孔雀魚 6 尾 → ★★★、大型缸金魚 3 尾 → ★★★、三項都過但 77 分 → ★☆☆、空間 100% 不能拿三星、三星提示內容、沒開設備／只缺打氣石／水溫太高等未達標情境、夾值與對齊（水溫、亮度、魚隻數）、魚種特性（清潔蝦加成、金魚高污染、小丑魚怕冷）、容量表、文字格式與教練建議。
- `AquariumValidatorTests`（21）：名稱必填與長度、魚隻數 0、各魚種 × 魚缸的容量上限與訊息、生態不平衡的問題清單與教練建議、創建魚缸日 1 小時／30 天邊界、換水日 30 天邊界、備註長度、回報順序。
- `AquariumSummaryTests`（12）：日期時間文字、換水日清單、健檢文字、完整造景清單、確認與成功 alert 訊息。
- `ScapeRandomizerTests`（5）：以可重現的亂數種子驗證 300 次隨機造景都**平衡、落在理想水溫 ±0.5°C、可以直接創建魚缸**，一定開好基本設備、保留名稱／創建魚缸日／換水日／備註／背景照片、同種子結果一致。
- `AquariumStoreTests`（11）：新增回傳累計座數、最新在最前、跨實例持久化、最多 30 座、刪除、清空、壞資料回退、三星缸統計、紀錄欄位與健檢數字快照。
- `AquariumCatalogTests`（10）：魚缸尺寸（容量與緩衝）、5 種魚與 4 種主題的設定、預設草稿是 87 分 ★★☆、SwiftUI 12 項與 UIKit 11 項元件檢核清單。
- `PhotoStickerTests`（9）：大圖縮成 256 px JPEG、直圖保持比例、小圖不放大、透明圖存成 PNG、壞資料回傳 nil、`TankTint` 混色與 LED 色票、亮度換算。

## 專案架構

```
AquaLab/
├─ AquaLab.xcodeproj/            Xcode 專案（由 Tools/gen_xcodeproj.py 產生，含共用 scheme）
├─ project.yml                   XcodeGen 規格（備用）
├─ Tools/
│  ├─ gen_xcodeproj.py           產生 project.pbxproj / scheme / workspace
│  ├─ make_artwork.py            用 Pillow 以程式繪製 App 圖示與背景插畫
│  └─ screenshots.sh             建置 + 用展示模式在模擬器重拍截圖（會等畫面真的渲染完）
├─ docs/screenshots/             README 使用的 20 張截圖
├─ AquaLab/
│  ├─ AquaLabApp.swift           App 入口、外觀設定、注入 AquariumStore
│  ├─ Models/
│  │  ├─ Aquarium.swift          TankTint / TankSize / FishSpecies / AquariumTheme / AquariumDraft / AquariumRecord
│  │  └─ ComponentCatalog.swift  「輸入元件一覽」清單資料
│  ├─ Logic/
│  │  ├─ EcologyEngine.swift     氧氣／水質／舒適度、星等、夾值對齊、教練建議（純邏輯）
│  │  ├─ AquariumValidator.swift 創建魚缸驗證與 AquariumIssue 訊息
│  │  ├─ AquariumSummary.swift   日期文字、造景清單、確認與成功訊息
│  │  └─ ScapeRandomizer.swift   隨機造景（保證合格）
│  ├─ State/
│  │  └─ AquariumStore.swift     @Observable + UserDefaults 持久化的「我的水族館」
│  ├─ Services/
│  │  └─ SoundPlayer.swift       AVAudioPlayer 播放 9 個短音效
│  ├─ Support/
│  │  ├─ Theme.swift             深海色票（SwiftUI + UIKit）、按鈕樣式
│  │  ├─ PhotoSticker.swift      PhotosPicker 照片縮圖與壓縮
│  │  └─ DemoLaunch.swift        DEBUG 展示模式啟動參數 + 截圖用範例資料
│  ├─ Views/
│  │  ├─ RootView.swift          TabView（造景／快速創建魚缸）
│  │  ├─ BuildView.swift         造景頁（所有 SwiftUI 輸入元件、餵食／換水互動、魚缸健檢、完整 alert 流程）
│  │  ├─ TankView.swift          Canvas + TimelineView 的即時魚缸
│  │  ├─ SectionCard.swift       造景頁卡片容器
│  │  ├─ AquariumCollectionView.swift  我的水族館 + 履歷統計
│  │  ├─ ComponentChecklistView.swift  輸入元件一覽
│  │  ├─ UIKitQuickView.swift    UIViewControllerRepresentable 轉接層
│  │  └─ UIKitAquariumViewController.swift  純 UIKit 表單（11 種 UIKit 元件）
│  └─ Resources/
│     ├─ Assets.xcassets         AppIcon、AccentColor、BackdropArt
│     └─ *.wav                   tap / toggle / tick / bubble / splash / feed / success / error / pick
└─ AquaLabTests/                 7 個 XCTest 檔（92 個測試）
```

- **單一狀態來源**：SwiftUI 分頁的所有輸入都綁在 `AquariumDraft`；UIKit 分頁由各控制項持有，送出時用 `makeDraft()` 轉成同一種 `AquariumDraft`，兩邊再共用 `EcologyEngine`、`AquariumValidator`、`AquariumSummary` 與 `AquariumStore`。
- **邏輯與畫面分離**：生態公式、驗證、文字組合、隨機造景都在 `Logic/`，不依賴 SwiftUI，因此可以在單元測試裡直接驗證。
- **沒有價錢**：整個 App 沒有任何金額計算；星等與三條指標就是唯一的「結果」。

## 展示模式（僅 DEBUG）

為了重拍 README 截圖，`DemoLaunch` 提供啟動參數快速切換狀態（不帶參數時完全不會生效）：

| 啟動參數 | 效果 |
|---|---|
| `-demoTab 1` | 直接開到「快速創建魚缸」分頁 |
| `-demoPreset reef` / `zen` / `neon` | 套用範例魚缸（reef：小藍的家 87 分 ★★☆；zen：枯山水・靜 91 分 ★★★＋背景照片；neon：霓虹礁岩 86 分 ★★☆） |
| `-demoScroll residents`（或 `environment`、`light`、`schedule`、`health`…） | 捲到指定卡片 |
| `-demoAlert confirm` / `unbalanced` / `overstocked` / `missingName` / `feed` / `overfed` / `success` | 自動跳出對應的 alert，或觸發一次餵食 |
| `-demoTab 1 -demoAlert uikit-confirm` / `uikit-success` / `uikit-unbalanced` | 自動填表並跳出 UIKit 的 `UIAlertController` |
| `-demoScroll uikit-bottom`（搭配 `-demoTab 1`） | 捲到 UIKit 表單底部 |
| `-demoSeedHistory -demoHistory` | 塞入三座範例魚缸並打開「我的水族館」 |
| `-demoChecklist` | 打開「輸入元件一覽」 |

重拍全部截圖（腳本會先等黑色 launch 畫面結束、確認畫面真的渲染完才截圖）：

```bash
Tools/screenshots.sh "iPhone 18 Pro"
```

## 素材與授權

- 網路素材只有 9 個 **CC0** 音效（Kenney *Interface Sounds*）；App 圖示、背景插畫與整個會動的魚缸都是本專案以程式原創，沒有使用任何第三方圖片。來源與轉檔方式詳見 [CREDITS.md](CREDITS.md)。
- 本專案程式碼僅供課程作業與學習使用。

## 版本備註

- `專案/AquaLab/`（本專案，第三版）：水族造景實驗室 — 沒有價錢、沒有卡片、會動的魚缸、生態平衡挑戰與星等、餵食／換水互動；涵蓋 **SwiftUI 12／12 ＋ UIKit 11／11**。
- `專案/BobaLab/`（第一版）與 `專案/FestaLab/`（第二版）是這個題目較早的兩個嘗試（手搖飲點餐、派對邀請卡），已封存保留、彼此獨立可各自開啟；依討論結果以 AquaLab 為最終版本。
