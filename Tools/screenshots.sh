#!/bin/bash
# 重新建置 App，並在已開機的 iPhone 模擬器上，用展示模式（DemoLaunch）拍下各狀態的截圖。
# 用法：Tools/screenshots.sh [simulator-device-name]
set -euo pipefail

cd "$(dirname "$0")/.."
DEVICE="${1:-iPhone 18 Pro}"
BUNDLE_ID="com.wcrae.AquaLab"
DERIVED="build/DerivedData"
APP="$DERIVED/Build/Products/Debug-iphonesimulator/AquaLab.app"
OUT="docs/screenshots"
PROBE="$OUT/.probe.png"

xcodebuild build \
  -project AquaLab.xcodeproj \
  -scheme AquaLab \
  -destination "platform=iOS Simulator,name=$DEVICE" \
  -derivedDataPath "$DERIVED" \
  -quiet

xcrun simctl boot "$DEVICE" 2>/dev/null || true
xcrun simctl bootstatus "$DEVICE" -b >/dev/null 2>&1 || true

# 每次都從乾淨的 App 資料開始（水族館、音效設定都歸零）。
xcrun simctl uninstall "$DEVICE" "$BUNDLE_ID" >/dev/null 2>&1 || true
xcrun simctl install "$DEVICE" "$APP"
xcrun simctl status_bar "$DEVICE" override --time "9:41" --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4 >/dev/null 2>&1 || true
mkdir -p "$OUT"

# 截一張探測圖：平均亮度太低（全黑）代表還停在黑色的 launch 畫面。
screen_is_ready() {
  xcrun simctl io "$DEVICE" screenshot "$PROBE" >/dev/null 2>&1 || return 1
  python3 - "$PROBE" <<'PY'
import sys
from PIL import Image
im = Image.open(sys.argv[1]).convert("L").resize((32, 64))
px = list(im.getdata())
sys.exit(0 if sum(px) / len(px) > 3 else 1)
PY
}

wait_until_rendered() {
  local tries=0
  while ! screen_is_ready; do
    tries=$((tries + 1))
    if [ "$tries" -ge 30 ]; then return 1; fi
    sleep 1
  done
  return 0
}

# 截到目標檔名，並確認不是全黑（若還是黑色 launch 畫面就等 3 秒重拍，最多 4 次）。
capture_ready_shot() {
  local name="$1"; local tries=0
  while [ "$tries" -lt 4 ]; do
    xcrun simctl io "$DEVICE" screenshot "$OUT/$name" >/dev/null 2>&1 || true
    if python3 - "$OUT/$name" <<'PY'
import sys
from PIL import Image
im = Image.open(sys.argv[1]).convert("L").resize((32, 64))
px = list(im.getdata())
sys.exit(0 if sum(px) / len(px) > 3 else 1)
PY
    then
      return 0
    fi
    tries=$((tries + 1))
    sleep 3
  done
  return 0
}

# 第一次冷啟動先暖機（模擬器第一次啟動 App 可能比較慢）。
xcrun simctl launch "$DEVICE" "$BUNDLE_ID" >/dev/null
sleep 1.5
wait_until_rendered || true
sleep 2
xcrun simctl terminate "$DEVICE" "$BUNDLE_ID" >/dev/null 2>&1 || true

shot() {
  local name="$1"; shift
  xcrun simctl terminate "$DEVICE" "$BUNDLE_ID" >/dev/null 2>&1 || true
  sleep 0.6
  xcrun simctl launch "$DEVICE" "$BUNDLE_ID" "$@" >/dev/null
  # 先等新的 App 的黑色 launch 畫面出現，避免把前一個 App 的畫面誤認為已渲染完成。
  sleep 1.5
  wait_until_rendered || true
  # 等動畫、延遲的展示動作（alert / sheet / 捲動 / 餵食）完成。
  sleep 3
  capture_ready_shot "$name"
  echo "captured $OUT/$name"
}

shot "01-home.png"
shot "02-reef.png" -demoPreset reef
shot "03-zen.png" -demoPreset zen
shot "04-neon.png" -demoPreset neon
shot "05-residents.png" -demoPreset reef -demoScroll residents
shot "06-environment.png" -demoPreset reef -demoScroll environment
shot "07-light.png" -demoPreset neon -demoScroll light
shot "08-schedule.png" -demoPreset reef -demoScroll schedule
shot "09-health.png" -demoPreset reef -demoScroll health
shot "10-feed.png" -demoPreset reef -demoAlert feed
shot "11-unbalanced-alert.png" -demoPreset reef -demoAlert unbalanced
shot "12-overstocked-alert.png" -demoPreset reef -demoAlert overstocked
shot "13-confirm-alert.png" -demoPreset zen -demoAlert confirm
shot "14-success-alert.png" -demoPreset zen -demoAlert success
shot "15-uikit-form.png" -demoTab 1
shot "16-uikit-confirm.png" -demoTab 1 -demoAlert uikit-confirm
shot "17-uikit-unbalanced.png" -demoTab 1 -demoAlert uikit-unbalanced
shot "18-uikit-bottom.png" -demoTab 1 -demoScroll uikit-bottom
shot "19-collection.png" -demoSeedHistory -demoHistory
shot "20-checklist.png" -demoChecklist

rm -f "$PROBE"
echo "done"
