#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="1.0.0"
DMG_NAME="CaffeineBar-${VERSION}.dmg"
TAP_NAME="local/caffeinebar"
TAP_DIR="${HOMEBREW_CAFFEINEBAR_TAP_DIR:-$HOME/.homebrew/tap/homebrew-caffeinebar}"

if ! command -v brew >/dev/null 2>&1; then
  echo "Homebrew が見つかりません。https://brew.sh からインストールしてください。" >&2
  exit 1
fi

"$ROOT/scripts/make-dmg.sh"

DMG_PATH="$ROOT/dist/$DMG_NAME"
SHA256="$(shasum -a 256 "$DMG_PATH" | awk '{print $1}')"

mkdir -p "$TAP_DIR/Casks"
if [[ ! -d "$TAP_DIR/.git" ]]; then
  git -C "$TAP_DIR" init -b main >/dev/null
fi

cat > "$TAP_DIR/Casks/caffeinebar.rb" <<EOF
cask "caffeinebar" do
  version "${VERSION}"
  sha256 "${SHA256}"

  url "file://${DMG_PATH}"
  name "CaffeineBar"
  desc "Menu bar app that controls macOS caffeinate"
  homepage "file://${ROOT}"

  depends_on macos: :ventura

  app "CaffeineBar.app"

  zap trash: [
    "~/Library/Preferences/local.caffeinebar.CaffeineBar.plist",
  ]
end
EOF

git -C "$TAP_DIR" add Casks/caffeinebar.rb
if ! git -C "$TAP_DIR" diff --cached --quiet; then
  git -C "$TAP_DIR" -c user.name="CaffeineBar" -c user.email="caffeinebar@local" commit -m "Update CaffeineBar cask" >/dev/null
fi

if ! brew tap | grep -qx "$TAP_NAME"; then
  HOMEBREW_NO_AUTO_UPDATE=1 brew tap "$TAP_NAME" "$TAP_DIR"
else
  CLONED_TAP="$(brew --repository)/Library/Taps/local/homebrew-caffeinebar"
  if [[ -d "$CLONED_TAP/.git" ]]; then
    git -C "$CLONED_TAP" fetch origin >/dev/null
    git -C "$CLONED_TAP" reset --hard origin/HEAD >/dev/null 2>&1 || git -C "$CLONED_TAP" reset --hard origin/main >/dev/null
  fi
fi

# Homebrew caches cask downloads by URL, so a rebuilt DMG needs a fresh fetch.
rm -f "$(brew --cache)/downloads/"*CaffeineBar* "$(brew --cache)/downloads/"*caffeinebar* 2>/dev/null || true

if pgrep -x CaffeineBar >/dev/null 2>&1; then
  echo "実行中の CaffeineBar を終了します。"
  osascript -e 'tell application "CaffeineBar" to quit' >/dev/null 2>&1 || true
  sleep 0.5
  pkill -x CaffeineBar >/dev/null 2>&1 || true
fi

if brew list --cask caffeinebar >/dev/null 2>&1; then
  HOMEBREW_NO_AUTO_UPDATE=1 brew reinstall --cask "$TAP_NAME/caffeinebar"
else
  HOMEBREW_NO_AUTO_UPDATE=1 brew install --cask --force "$TAP_NAME/caffeinebar"
fi

echo
echo "Homebrew でインストールしました。"
echo "起動: open /Applications/CaffeineBar.app"
echo "更新: ./scripts/install-homebrew.sh"
echo "削除: brew uninstall --cask caffeinebar"
