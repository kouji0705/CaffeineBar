# CaffeineBar

macOS のメニューバーから、標準コマンド `/usr/bin/caffeinate` を操作してスリープを防ぐ軽量アプリです。AI エージェントの長時間実行、ビルド、バッチ処理のあいだに Mac がアイドルスリープしないようにします。

## 機能一覧

- メニューバー常駐（Dock には表示しない）
- スリープ防止の開始 / 解除
- 実行時間の指定（15分 / 30分 / 1時間 / 2時間 / 4時間 / 8時間 / 無期限）
- 実行中の残り時間表示、無期限時の経過時間表示
- 指定時間経過後の自動解除
- ディスプレイスリープ防止の切り替え（既定ではディスプレイのスリープを許可）
- ログイン時の自動起動（`SMAppService`）
- 最後に選んだ実行時間とディスプレイ設定の保存（`UserDefaults`）
- ライトモード / ダークモード対応

ログイン時にアプリが起動しても、スリープ防止は自動では始まりません。

## 必要な開発環境

- macOS 13 Ventura 以降
- Xcode 15 以降（コマンドラインツールを含む）
- Apple Silicon または Intel Mac

外部ライブラリ、Electron、Tauri は使いません。有料の Apple Developer Program は不要です。

## ビルド方法

### Xcode

1. `CaffeineBar.xcodeproj` を開く
2. スキーム `CaffeineBar` を選ぶ
3. Run で実行する

### コマンドライン

```bash
chmod +x scripts/build.sh scripts/make-dmg.sh scripts/install.sh
./scripts/build.sh
```

成功すると `dist/CaffeineBar.app` ができます。

配布用の DMG を作る場合:

```bash
./scripts/make-dmg.sh
```

成功すると `dist/CaffeineBar-1.0.0.dmg` ができます。

テスト:

```bash
xcodebuild \
  -project CaffeineBar.xcodeproj \
  -scheme CaffeineBar \
  -destination "platform=macOS" \
  CODE_SIGN_IDENTITY="-" \
  CODE_SIGNING_REQUIRED=NO \
  test
```

## インストール方法

配布形式は DMG です。`dist/CaffeineBar-1.0.0.dmg` を開き、`CaffeineBar.app` を `Applications` フォルダへドラッグしてください。

1. DMG をダブルクリックして開く
2. `CaffeineBar` を `Applications` にドラッグする
3. DMG を取り出す
4. アプリを起動する

```bash
open dist/CaffeineBar-1.0.0.dmg
```

起動:

```bash
open /Applications/CaffeineBar.app
```

コマンドラインから DMG 経由で入れる場合:

```bash
./scripts/install.sh
```

このスクリプトは DMG を作成してマウントし、アプリを Applications にコピーします。

ログイン時の自動起動は、アプリを `/Applications` など安定した場所に置いてから有効にしてください。

このアプリは個人利用向けの ad-hoc 署名です。初回起動で macOS が確認を求めた場合は、システム設定の「プライバシーとセキュリティ」から開いてください。インターネット経由で受け取った DMG では、次も使えます。

```bash
xattr -dr com.apple.quarantine /Applications/CaffeineBar.app
```

### Homebrew

公式の `homebrew-core` / `homebrew-cask` には未登録です。個人利用向けに、この Mac 上のローカル tap から入れられます。Homebrew も同じ DMG を使います。

```bash
chmod +x scripts/install-homebrew.sh
./scripts/install-homebrew.sh
```

このスクリプトは DMG を作成し、ローカル tap `local/caffeinebar` を作って `brew install --cask` します。2回目以降も同じコマンドで更新できます。

Homebrew で入れたあとの更新・削除:

```bash
./scripts/install-homebrew.sh
brew uninstall --cask caffeinebar
```

## アンインストール方法

1. メニューバーの CaffeineBar から「終了」を選ぶ
2. ログイン時起動を使っていた場合は、メニューで「ログイン時に起動」をオフにする
3. アプリ本体を削除する

Homebrew で入れた場合:

```bash
brew uninstall --cask caffeinebar
brew untap local/caffeinebar
defaults delete local.caffeinebar.CaffeineBar
```

DMG から入れた場合:

```bash
rm -rf /Applications/CaffeineBar.app
rm -rf ~/Applications/CaffeineBar.app
defaults delete local.caffeinebar.CaffeineBar
```

## スリープ防止の仕組み

CaffeineBar は独自の電源制御 API を直接叩かず、macOS 標準の `caffeinate` を子プロセスとして起動します。

- 既定: `caffeinate -i -w <アプリのPID>`
  - Mac 本体のアイドルスリープだけを防ぎ、ディスプレイのスリープは許可します。
- 「ディスプレイのスリープも防止」がオンのとき: `caffeinate -i -d -w <アプリのPID>`
- 時間指定があるとき: 上記に `-t <秒数>` を追加します。
- `-w` により、アプリ本体が終了または異常終了すると `caffeinate` も終了し、スリープ防止が残らないようにします。

停止時は、このアプリが起動した `caffeinate` プロセスだけを終了します。他のアプリやターミナルが起動した `caffeinate` には触れません。管理者権限は不要です。

## 既知の制約

- MacBook の蓋を閉じたときのスリープ防止（クラムシェル運用）は対象外です。
- システムの強制スリープ、バッテリー切れ、電源設定の変更までは防げません。
- ログイン項目の登録は、アプリの配置場所や macOS の許可状態によって失敗することがあります。その場合はシステム設定のログイン項目を確認してください。
- 残り時間の表示更新はスリープ防止中のみ1秒間隔で行い、停止中はタイマーを動かしません。
- 個人利用向けの ad-hoc 署名です。他の Mac へ配布する場合は、別途署名と公証が必要です。

## ライセンス

MIT License です。詳細は [LICENSE](LICENSE) を見てください。

## 貢献

変更は Pull Request 経由で受け付けます。手順は [CONTRIBUTING.md](CONTRIBUTING.md) を見てください。
