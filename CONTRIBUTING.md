# Contributing

CaffeineBar への変更は、原則として Pull Request 経由で入れます。`main` への直接コミットや直接 push はしません。

## 流れ

1. `main` から作業ブランチを切る
2. 変更をコミットする
3. リモートへ push する
4. Pull Request を作る
5. レビューと確認のあと、PR をマージする

```bash
git checkout main
git pull
git checkout -b feature/short-description
# 変更する
git add .
git commit -m "変更の理由が分かるメッセージ"
git push -u origin HEAD
gh pr create
```

## 方針

- 1つの PR では、1つの目的に絞る
- ビルドとテストが通る状態で出す
- UI 文言は日本語のままにする
- ライセンスは MIT とする
