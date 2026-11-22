#!/usr/bin/env bash
# Capture per-font screenshots for M0.1 FontTestScreen on one device.
# Usage: tool/capture_font_qa.sh ios|android
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/docs/font_qa"
mkdir -p "$OUT"
PLATFORM="${1:?platform ios|android}"

FONTS=(Cairo ReemKufi BalooBhaijaan2 Tajawal ReadexPro NotoKufiArabic NotoNaskhArabic)

if [[ "$PLATFORM" == "ios" ]]; then
  DEVICE="B67260E0-4600-4F0B-9BE6-B0CCC0CB6034"
  PREFIX="ios"
elif [[ "$PLATFORM" == "android" ]]; then
  DEVICE="emulator-5554"
  PREFIX="android"
else
  echo "platform must be ios or android" >&2
  exit 1
fi

slug() {
  echo "$1" | tr '[:upper:]' '[:lower:]'
}

cd "$ROOT"

for FAMILY in "${FONTS[@]}"; do
  SLUG="$(slug "$FAMILY")"
  DEST="$OUT/${PREFIX}_${SLUG}.png"
  echo "=== $PLATFORM $FAMILY -> $DEST ==="
  LOG="$(mktemp)"
  # shellcheck disable=SC2028
  flutter run -d "$DEVICE" --dart-define="FONT_QA_FOCUS=$FAMILY" >"$LOG" 2>&1 &
  RUN_PID=$!

  # Wait until the app has synced (or fail after timeout).
  READY=0
  for _ in $(seq 1 400); do
    if grep -q "Flutter run key commands" "$LOG"; then
      READY=1
      break
    fi
    if ! kill -0 "$RUN_PID" 2>/dev/null; then
      echo "flutter run exited early:" >&2
      cat "$LOG" >&2
      exit 1
    fi
    sleep 1
  done
  if [[ "$READY" -ne 1 ]]; then
    echo "timeout waiting for app:" >&2
    tail -50 "$LOG" >&2
    kill "$RUN_PID" 2>/dev/null || true
    exit 1
  fi
  sleep 2

  if [[ "$PLATFORM" == "ios" ]]; then
    xcrun simctl io "$DEVICE" screenshot "$DEST"
  else
    adb -s "$DEVICE" exec-out screencap -p >"$DEST"
  fi
  ls -la "$DEST"

  # Quit flutter run gracefully if possible, else kill.
  kill "$RUN_PID" 2>/dev/null || true
  wait "$RUN_PID" 2>/dev/null || true
  # Ensure the app process is gone before next build.
  sleep 1
  rm -f "$LOG"
done

echo "Done $PLATFORM captures in $OUT"
