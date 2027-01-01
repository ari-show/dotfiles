# ghtkn agent の常駐

ghtkn のトークンを保持する agent を、macOS の LaunchAgent でログイン時に裏で起動します。
agent のためにターミナルを 1 画面開いておく必要はありません。

## 使用感

| 場面 | 動き |
|---|---|
| Mac にログイン | agent が裏で起動する（ロックされた状態） |
| 最初に `ghtkn get` / `exec` / `auth` を実行 | パスフレーズを 1 回入力すると、そのまま続きが実行される |
| 2 回目以降 | 何も聞かれない |
| agent が異常終了した | 自動で再起動する。次の実行時にパスフレーズを 1 回入力する |
| `ghtkn agent stop` で止めた | 止まったまま。次に `ghtkn get` などを実行すると起動する |

パスフレーズは agent を起動するたびに 1 回必要です。ghtkn はパスフレーズを保存しない設計で、
この dotfiles でも保存や自動入力はしません。

unlock とは別に、GitHub のトークンが期限切れになると `ghtkn auth ari-show/none` での再認証が必要です。
この設定では refresh token による自動更新（`ghtkn agent unlock --enable-refresh`）は使いません。

## 有効化

`make setup` には含めていません。Nix profile に `ghtkn` を入れて `make ghtkn` で設定を
リンクしたあと、macOS のログインユーザーで 1 回実行します。

```bash
ghtkn agent stop     # 手動で起動した agent が動いている場合だけ
make ghtkn-agent
source ~/.zshrc      # 開いているターミナルに関数を読み込む
ghtkn get ari-show/none > /dev/null   # agent を初めて使うマシンでは、決めたパスフレーズを 2 回入力する
```

`ghtkn auth ari-show/none` をまだ実行していない場合、最後のコマンドは認証を求めるエラーになります。
その場合は `ghtkn auth ari-show/none` を実行してください。

## Codex や Git から使う場合

自動で unlock を促すのは、対話中の zsh で自分が `ghtkn` を実行したときだけです。
Codex・Claude Code・Git credential helper・スクリプトから呼ばれた `ghtkn` は、ロック中なら
エラーになります。Mac にログインしたら、先に自分のターミナルで一度 unlock してください。

```bash
ghtkn agent unlock
```

## 確認・再起動・停止

```bash
# 起動しているか、ロック中か
ghtkn agent status
# 直近の起動のログ
cat ~/Library/Logs/ghtkn-agent.log
# 離席時などにロックだけする
ghtkn agent lock
# ghtkn を更新したあとに新しい版で起動し直す（ロックされる）
launchctl kickstart -k "gui/$(id -u)/com.dotfiles.ghtkn-agent"
# 常駐をやめる（plist も削除）
make ghtkn-agent-uninstall
```

更新しても、起動中の agent は古い版のまま動き続けます。版は `ghtkn agent status` の
`agent_version` で確認できます。

## 仕組み

- [`.config/launchd/com.dotfiles.ghtkn-agent.plist`](../.config/launchd/com.dotfiles.ghtkn-agent.plist):
  `~/.nix-profile/bin/ghtkn agent start` をログイン時に実行します。再起動するのは異常終了時だけです。
- [`bootstrap/ghtkn-agent.pm`](../bootstrap/ghtkn-agent.pm): plist を `~/Library/LaunchAgents/` に
  コピーして登録します。登録済みで変更が無ければ何もしないので、再実行してもロックされません。
- [`config/ghtkn.zsh`](../config/ghtkn.zsh): `ghtkn` と同名の zsh 関数です。`.zshrc` から読み込みます。
  一時的に関数を通さず実行するには `command ghtkn ...` を使います。

Linux では LaunchAgent を使えないため、agent は自分で起動してください。ロック中に
パスフレーズを聞く動きは同じです。
