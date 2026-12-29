# 素材來源與授權

本專案**沒有使用任何第三方圖片**：App 圖示、背景插畫、整個會動的魚缸（魚、水草、氣泡、飼料、光線）全部由程式繪製（SwiftUI `Canvas` 或 Pillow 腳本）。唯一的網路素材是 9 個 **CC0 1.0（公共領域）** 音效，可自由用於個人與商業用途，無需署名（此處仍自願標註）。

## 圖片與插畫

| 檔案 | 來源 | 授權 | 用在哪裡 |
|---|---|---|---|
| `AquaLab/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png` | 作者原創，由 `Tools/make_artwork.py`（Pillow）以程式繪製：深海夜空、LED 燈罩、玻璃魚缸、水草、底砂與三隻魚 | 本專案自有 | App 圖示（1024 × 1024） |
| `AquaLab/Resources/Assets.xcassets/BackdropArt.imageset/BackdropArt.png` | 作者原創，由 `Tools/make_artwork.py`（Pillow）以程式繪製：星空、月牙、夕陽與海面波光 | 本專案自有 | 範例魚缸「枯山水・靜」「霓虹礁岩」的背景照片，也是「我的水族館」範例紀錄的背景 |
| 魚缸預覽（`TankView`） | 作者原創，以 SwiftUI `Canvas`、`TimelineView`、`Path` 與漸層即時繪製：魚、水草、氣泡、飼料、光線、底砂、石組、沉船、珊瑚、過濾器、加熱棒 | 本專案自有 | 設計頁主視覺、水族館縮圖 |

> 使用者透過 `PhotosPicker` 從自己相簿選的照片只會縮成 256 px 小圖，存在該台手機的 App 資料（UserDefaults）裡，不會上傳、也不會打包進 App。

## 音效

全部選自 **Kenney — Interface Sounds (1.0)**（<https://www.kenney.nl>），透過 OpenGameArt 取得：<https://opengameart.org/content/interface-sounds>。授權為 **Creative Commons Zero (CC0 1.0)**。原始檔為 OGG，已用 ffmpeg 轉成 44.1 kHz、單聲道、16-bit WAV 並放在 `AquaLab/Resources/`。

| 專案內檔案 | Kenney 原始檔 | 用途 |
|---|---|---|
| `tap.wav` | `Audio/select_003.ogg` | 選擇魚種／尺寸／主題、按下創建魚缸 |
| `toggle.wav` | `Audio/toggle_002.ogg` | 切換設備開關、複製造景清單 |
| `tick.wav` | `Audio/tick_004.ogg` | 調整魚隻數、水溫、亮度、快選創建魚缸日 |
| `bubble.wav` | `Audio/glass_004.ogg` | 隨機造景完成時的氣泡音效（魚缸抖一下） |
| `splash.wav` | `Audio/drop_002.ogg` | 「換水」的水滴聲 |
| `feed.wav` | `Audio/pluck_001.ogg` | 「餵食」時飼料落下 |
| `success.wav` | `Audio/confirmation_002.ogg` | 創建魚缸成功 |
| `error.wav` | `Audio/error_007.ogg` | 魚太多、水質／氧氣／舒適度不足、日期不合格、餵太多 |
| `pick.wav` | `Audio/pluck_002.ogg` | 「隨機造景」選定時 |

Kenney 的 `License.txt` 寫明：*License: (Creative Commons Zero, CC0) — This content is free to use in personal, educational and commercial projects.*

## 字型與圖示

- 文字使用系統字型（SF / 蘋方），圖示使用內建 SF Symbols，沒有另外嵌入字型檔或圖示包。
