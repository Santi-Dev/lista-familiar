#!/usr/bin/env bash
# Uso: scripts/screenshots.sh [-d "iPhone 17 Pro Max"] [pantalla ...]
# Compila la app para el simulador y captura cada pantalla (-PREVIEW_SCREEN) en claro y oscuro,
# con datos de ejemplo y sin red. Deja los PNG en build/screenshots/<pantalla>-<light|dark>.png.
# Para la App Store usa -d "iPhone 17 Pro Max" (1320×2868).
set -euo pipefail
cd "$(dirname "$0")/.."

DEVICE="iPhone 17"
if [ "${1:-}" = "-d" ]; then DEVICE="$2"; shift 2; fi
SCREENS=("$@")
[ ${#SCREENS[@]} -gt 0 ] || SCREENS=(welcome login register family-setup lists detail settings create-list item-form)

BUNDLE_ID=com.santidev.listafamiliar
DERIVED=build/DerivedData
OUT=build/screenshots

UDID=$(xcrun simctl list devices available | grep -F "$DEVICE (" | head -1 | grep -oE "[0-9A-F-]{36}" || true)
[ -n "$UDID" ] || { echo "No hay ningún simulador llamado «$DEVICE»"; exit 1; }

echo "Compilando…"
xcodebuild build -quiet -project ios/ListaFamiliar.xcodeproj -scheme ListaFamiliar \
  -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath "$DERIVED"
APP="$DERIVED/Build/Products/Debug-iphonesimulator/ListaFamiliar.app"

xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl install "$UDID" "$APP"
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 || true

mkdir -p "$OUT"
for mode in light dark; do
  xcrun simctl ui "$UDID" appearance "$mode"
  for s in "${SCREENS[@]}"; do
    xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
    xcrun simctl launch "$UDID" "$BUNDLE_ID" -PREVIEW_SCREEN "$s" >/dev/null
    sleep 5
    xcrun simctl io "$UDID" screenshot "$OUT/$s-$mode.png" 2>/dev/null
    echo "  $OUT/$s-$mode.png"
  done
done
xcrun simctl status_bar "$UDID" clear || true
