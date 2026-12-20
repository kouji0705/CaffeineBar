#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${VERSION:-1.0.0}"
APP_NAME="CaffeineBar.app"
VOLUME_NAME="CaffeineBar"
DMG_PATH="$ROOT/dist/CaffeineBar-${VERSION}.dmg"

"$ROOT/scripts/make-dmg.sh"

if [[ ! -f "$DMG_PATH" ]]; then
  echo "DMG が見つかりません: $DMG_PATH" >&2
  exit 1
fi

if pgrep -x CaffeineBar >/dev/null 2>&1; then
  echo "実行中の CaffeineBar を終了します。"
  osascript -e 'tell application "CaffeineBar" to quit' >/dev/null 2>&1 || true
  sleep 0.5
  pkill -x CaffeineBar >/dev/null 2>&1 || true
fi

if [[ -d "/Volumes/$VOLUME_NAME" ]]; then
  hdiutil detach "/Volumes/$VOLUME_NAME" -quiet || hdiutil detach "/Volumes/$VOLUME_NAME" -force
fi

ATTACH_OUTPUT="$(hdiutil attach -nobrowse -noverify "$DMG_PATH")"
MOUNT_POINT="$(echo "$ATTACH_OUTPUT" | awk '/\/Volumes\// {print substr($0, index($0,$3)); exit}')"
if [[ -z "$MOUNT_POINT" || ! -d "$MOUNT_POINT/$APP_NAME" ]]; then
  MOUNT_POINT="/Volumes/$VOLUME_NAME"
fi

cleanup() {
  if [[ -d "$MOUNT_POINT" ]]; then
    hdiutil detach "$MOUNT_POINT" -quiet || hdiutil detach "$MOUNT_POINT" -force || true
  fi
}
trap cleanup EXIT

if [[ ! -d "$MOUNT_POINT/$APP_NAME" ]]; then
  echo "DMG 内に $APP_NAME が見つかりません。" >&2
  exit 1
fi

DEST_DIR="/Applications"
if [[ ! -w "$DEST_DIR" ]]; then
  DEST_DIR="$HOME/Applications"
  mkdir -p "$DEST_DIR"
  echo "/Applications に書き込めないため、$DEST_DIR にインストールします。"
fi

rm -rf "$DEST_DIR/$APP_NAME"
cp -R "$MOUNT_POINT/$APP_NAME" "$DEST_DIR/$APP_NAME"
echo "インストールしました: $DEST_DIR/$APP_NAME"
