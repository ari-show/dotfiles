# dotfiles

macOS と Linux で使う設定ファイルとツールを管理しています。
設定のリンクには `make`、CLI ツールの管理には Nix を使います。

## セットアップ

```bash
git clone https://github.com/ShotaArima/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

Nix が未インストールの場合は `bash nix-install.sh` を実行し、新しいターミナルを開きます。
[Nix Flakes を有効にしたうえで](./docs/setup-reference.md#2-flakes-の有効化)、ツールを追加し、設定を反映します。

```bash
cd ~/dotfiles
nix profile add ./nix#dotfiles-tools
make setup
```

`make setup` は設定ファイルをリンクし、SSH や Codex の設定も行います。一部の処理には管理者権限が必要です。
macOS では、設定を現在のシェルに反映するには `source ~/.zprofile` を実行するか、ターミナルを開き直してください。
既に `dotfiles-tools` を追加している場合など、詳しい手順は[セットアップ詳細](./docs/setup-reference.md)を参照してください。

## 更新

```bash
cd ~/dotfiles
git pull
make setup     # 設定を反映
make nix-sync  # ツールを更新
```

利用できるコマンドは `make help` で確認できます。Nix の問題を調べるには `make nix-doctor` を実行してください。

## 構成

- `config/` — シェルと OS ごとの設定
- `.config/` — アプリケーションの設定
- `nix/` — Nix で管理するツール
- `bootstrap/`、`scripts/` — セットアップと補助スクリプト
- `docs/` — 個別の手順と補足

## ドキュメント

- [セットアップ詳細](./docs/setup-reference.md) — Nix、各ツールの設定、トラブルシューティング
- [macOS セットアップ](./docs/mac.md) — Mac でのセットアップと更新
- [ドキュメント一覧](./docs/README.md) — アプリやツールごとの手順
