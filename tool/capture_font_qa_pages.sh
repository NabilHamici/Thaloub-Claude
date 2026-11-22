#!/usr/bin/env bash
# One flutter run + PageView Next taps; screenshot each font page.
# Usage: tool/capture_font_qa_pages.sh ios|android
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/docs/font_qa"
mkdir -p "$OUT"
PLATFORM="${1:?ios|android}"

FONTS=(Cairo ReemKufi BalooBhaijaan2 Tajawal ReadexPro NotoKufiArabic NotoNaskhArabic)

if [[ "$PLATFORM" == "ios" ]]; then
  DEVICE="B67260E0-4600-4F0B-9BE6-B0CCC0CB6034"
  PREFIX="ios"
elif [[ "$PLATFORM" == "android" ]]; then
  DEVICE="emulator-5554"
  PREFIX="android"
else
  exit 1
fi

slug() { echo "$1" | tr '[:upper:]' '[:lower:]'; }

cd "$ROOT"
pkill -f "flutter run" 2>/dev/null || true
sleep 1

LOG="$(mktemp)"
flutter run -d "$DEVICE" >"$LOG" 2>&1 &
RUN_PID=$!

READY=0
for _ in $(seq 1 400); do
  if grep -q "Flutter run key commands" "$LOG"; then READY=1; break; fi
  if ! kill -0 "$RUN_PID" 2>/dev/null; then
    echo "flutter run died:"; tail -80 "$LOG"; exit 1
  fi
  sleep 1
done
[[ "$READY" == 1 ]] || { echo timeout; tail -80 "$LOG"; exit 1; }
sleep 3

# Resolve tap point for the Next button (bottom-right, ~48dp tall bar).
if [[ "$PLATFORM" == "android" ]]; then
  SIZE="$(adb -s "$DEVICE" shell wm size | tr -d '\r' | awk -F': ' '{print $2}')"
  W="${SIZE%x*}"; H="${SIZE#*x}"
  # Next is right half of bottom button row.
  TAP_X=$(( W * 3 / 4 ))
  TAP_Y=$(( H - 40 ))
  echo "Android ${W}x${H} Next tap ${TAP_X},${TAP_Y}"
else
  # iPhone 17 Pro landscape points (logical); simctl screenshot is pixels @3x.
  # Prefer swipe left to go to next page (PageView).
  echo "iOS: using swipe for next page"
fi

for i in "${!FONTS[@]}"; do
  FAMILY="${FONTS[$i]}"
  SLUG="$(slug "$FAMILY")"
  DEST="$OUT/${PREFIX}_${SLUG}.png"
  echo "capture $DEST"
  sleep 1
  if [[ "$PLATFORM" == "ios" ]]; then
    xcrun simctl io "$DEVICE" screenshot "$DEST"
  else
    adb -s "$DEVICE" exec-out screencap -p >"$DEST"
  fi
  ls -la "$DEST"

  # Advance page except after last.
  if [[ "$i" -lt $((${#FONTS[@]} - 1)) ]]; then
    if [[ "$PLATFORM" == "android" ]]; then
      adb -s "$DEVICE" shell input tap "$TAP_X" "$TAP_Y"
    else
      # Swipe left (next page) in landscape: from mid-right to mid-left.
      # simctl doesn't swipe; use AppleScript / cliclick if present, else osascript.
      if command -v cliclick >/dev/null 2>&1; then
        # Rough Simulator window center — fragile; prefer Flutter hotkeys via stdin.
        true
      fi
      # Send 'N' is not wired; tap via Flutter service — use adb-like:
      # xcrun simctl is limited; use `osascript` to keystroke right arrow? PageView needs drag.
      # Fallback: printf to flutter run stdin is unavailable when backgrounded.
      # Use `idb` if available:
      if command -v idb >/dev/null 2>&1; then
        idb ui swipe --udid "$DEVICE" 700 200 200 200
      else
        # Python Quartz click swipe on Simulator — last resort: relaunch focus builds.
        python3 - <<'PY'
import subprocess, time
# Use simctl spawn to run a tiny AppleScript via osascript clicking Next area.
# Landscape iPhone 17 Pro bezel-dependent; click bottom-right of frontmost Simulator.
subprocess.run([
  'osascript','-e',
  '''tell application "System Events"
    tell process "Simulator"
      set frontmost to true
      -- click approximate Next button in landscape
      click at {1050, 820}
    end tell
  end tell'''
], check=False)
time.sleep(0.5)
PY
      fi
    fi
    sleep 1.2
  fi
done

kill "$RUN_PID" 2>/dev/null || true
wait "$RUN_PID" 2>/dev/null || true
echo "Done $PLATFORM"
ls -la "$OUT"/${PREFIX}_*.png
