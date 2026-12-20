#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CONFIGURATION="${CONFIGURATION:-Release}"
DERIVED_DATA="${DERIVED_DATA:-$ROOT/build/DerivedData}"
DIST_DIR="${DIST_DIR:-$ROOT/dist}"
APP_NAME="CaffeineBar.app"

cd "$ROOT"

xcodebuild \
  -project CaffeineBar.xcodeproj \
  -scheme CaffeineBar \
  -configuration "$CONFIGURATION" \
  -destination "platform=macOS" \
  -derivedDataPath "$DERIVED_DATA" \
  CODE_SIGN_IDENTITY="-" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=YES \
  DEVELOPMENT_TEAM="" \
  build

BUILT_APP="$DERIVED_DATA/Build/Products/$CONFIGURATION/$APP_NAME"
if [[ ! -d "$BUILT_APP" ]]; then
  echo "ビルド成果物が見つかりません: $BUILT_APP" >&2
  exit 1
fi

mkdir -p "$DIST_DIR"
rm -rf "$DIST_DIR/$APP_NAME"
cp -R "$BUILT_APP" "$DIST_DIR/$APP_NAME"

echo "生成しました: $DIST_DIR/$APP_NAME"
