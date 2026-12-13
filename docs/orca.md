# Orca の設定とブラウザ拡張

`.config/orca/settings-reference.json` は、この Mac の Orca の設定から外観、
ターミナル、エディタ、ブラウザの一部を選んで記録した参照用スナップショットです。
2026-12-11 時点の値であり、全設定や標準値との差分の一覧ではありません。
別の環境では Orca の Settings 画面で対応する値を手動で設定してください。

現在の Orca はこのファイルを読み込まず、`make orca` も適用しません。
一般設定を dotfiles から読み込む機能は [upstream PR #43604](https://github.com/stablyai/orca/pull/43604)
で提案中です。採用後もキーや挙動を確認してから移行してください。
現在の設定はプロファイルの SQLite データベースに保存され、ワークスペース情報や
アカウント情報も含むため、データベースのコピーや直接編集は行いません。
認証情報、端末固有のパス、ブラウザのデータや拡張の状態はこのスナップショットに含めません。

キーバインドは別途 `~/.orca/keybindings.json` で管理できます。この Mac には
カスタムファイルがないため、ここでは設定していません。

## Orca の更新

Apple Silicon Mac で `make orca-update` を実行すると、GitHub の最新安定版を
`nix/orca-source.json` に固定し、Nix ビルドを確認してから `dotfiles-tools` の
profile を更新します。`gh` と、ローカルの dotfiles flake からインストール済みの
`dotfiles-tools` が必要です。更新後の固定ファイルはコミットしてください。
Orca の起動中は、更新を反映するためにアプリを再起動してください。

## 1Password 拡張

1. Settings → Experimental → Browser extensions を有効にして Orca を再起動する。
2. Orca のブラウザで [1Password の Chrome Web Store ページ](https://chromewebstore.google.com/detail/1password-password-manage/aeblfdkhhhdcdjpifhhbdiojplfjncoa) を開き、Add to Orca を選ぶ。
3. 画面の案内に従って 1Password にサインインする。

この Mac では拡張機能の設定は有効ですが、調査時点では拡張は未インストールでした。
拡張のインストール自体は設定ファイルから再現できず、各環境で操作が必要です。
対応するブラウザプロファイルやリモート環境の制限は
[Orca のブラウザの説明](https://orca.dev/docs/browser/overview) を参照してください。
