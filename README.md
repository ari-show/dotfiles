# dotfiles

macOS / Linux 向けの個人設定ファイル（dotfiles）を管理するリポジトリ。
Nix + make + perl でセットアップを自動化している。

## 目次

- [構成](#構成)
- [セットアップ方法](#セットアップ方法)
- [更新を手元に反映する](#更新を手元に反映する)
- [セットアップ方式の使い分け](#セットアップ方式の使い分け)
- [補足: dotfiles-tools の取得方法について](#補足-dotfiles-tools-の取得方法について)
- [ドキュメント](#ドキュメント)

## 構成

Orca の設定の再現と 1Password ブラウザ拡張については [Orca の設定](./docs/orca.md) を参照してください。

```
dotfiles/
├── bootstrap/      # セットアップ用の perl スクリプト
├── config/         # OS ごとの設定ファイル（mac / linux）
├── .config/        # ~/.config 配下にリンクする設定（wezterm / ghostty / herdr / nix / karabiner など）と ssh の追加設定
├── docs/           # 各種ドキュメント（docs/README.md が入り口）
├── nix/            # flake.nix（dotfiles-tools の定義）
├── scripts/        # 補助スクリプト（nix-doctor / outdated など）
├── Brewfile        # macOS の Homebrew パッケージ（暫定棚卸し）
├── makefile        # セットアップ用ターゲット（make help で一覧）
├── nix-install.sh  # Nix のインストールスクリプト
└── nix-repair.sh   # macOS アップグレード後の /nix 修復スクリプト
```

`config/` はシェルや OS 別の設定、`.config/` はアプリの設定を管理します。
Ghostty と Nix のセットアップは、絶対パスの `XDG_CONFIG_HOME` が設定されていれば
その配下にリンクします。未設定・空・相対パスの場合は `~/.config` を使います。
他のアプリのセットアップは現在 `~/.config` 固定です。環境変数を変更した場合、
セットアップ時とアプリ起動時の両方で同じ値を使ってください。既存の場所のリンクは自動削除しません。

## セットアップ方法

### 0) リポジトリのクローン

SSH 鍵を GitHub に登録済みの場合:

```bash
git clone git@github.com:ShotaArima/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

SSH 鍵を未設定の場合は HTTPS でも clone できます。

```bash
git clone https://github.com/ShotaArima/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

macOS の `Brewfile` は、この Mac に直接インストールされていた Homebrew
パッケージの暫定的な棚卸しです。CLI は原則 Nix、GUI アプリは必要に応じて
Homebrew で管理します。Nix と重複する項目も移行確認が済むまでは残しています。
別の Mac では内容を確認してから、必要に応じて次を実行してください。

```bash
brew bundle check --file=./Brewfile
brew bundle install --file=./Brewfile
```

`make setup` は Homebrew のインストールを実行しません。削除候補の確認や
Nix への移行手順は [Homebrew の管理](./docs/homebrew.md) を参照してください。

---

### 1) Nix の確認

以下のコマンドが実行できれば、Nix はすでに利用可能です。

```bash
command -v nix
nix --version
```

表示される場合は、`2) Flakes の有効化` に進んでください。

---

### 1-1) Nix のインストール
- このShell Scriptを実行し、Nixをインストールしてください

```bash
bash nix-install.sh
```

Nix がすでに入っている場合、このスクリプトはインストーラを実行しません。
`nix` が PATH に無くても `/nix/var/nix/profiles/default/bin/nix` があれば「インストール済み」と判定します。
macOS で `Nix Store` ボリュームだけが残っている場合は、既存のボリュームを消さないよう中止して `make nix-repair` を案内します。

- インストール後、新しいターミナルを開き直してください。

```bash
nix --version
```

> 補足: `nix: command not found` になる場合は、まず `make nix-doctor` で原因を切り分けてください。
> `/nix` が無い場合は 1-2、Nix はあるのに PATH に入っていない場合は 1-3 を参照してください。

---

### 1-2) macOS アップグレード後に Nix が消えた場合

macOS のメジャーアップグレードで `/etc/synthetic.conf` / `/etc/fstab` / `/etc/zshrc` が初期化されると、
`/nix` が消えて `nix: command not found` になります。このとき `Nix Store` ボリューム自体（store の中身）は残っていて、
`/Volumes/Nix Store` にマウントされています。

以下で消えた設定を復元し、`/nix` にマウントし直します（sudo が必要）。

```bash
cd ~/dotfiles
make nix-repair
```

復元するもの:

- `/etc/synthetic.conf` の `nix` 行（`/nix` ディレクトリ）
- `/etc/fstab` の `/nix` マウント行
- `/Library/LaunchDaemons/org.nixos.darwin-store.plist`（起動時にボリュームを復号して `/nix` にマウント）
- `/etc/zshrc` / `/etc/bashrc` の Nix 初期化フック

`/nix` を再起動なしで作れなかった場合はその旨を表示して終了するので、再起動後にもう一度 `make nix-repair` を実行してください。

---

### 1-3) Nix は入っているのに `nix: command not found` になる場合

`/nix` も `nix-daemon` も正常なのに、特定のターミナルでだけ `nix` が見つからないことがあります。
次のコマンドで、Nix が入っているかと、このシェルの PATH に入っているかを分けて確認できます（何も変更しません）。

```bash
cd ~/dotfiles
make nix-doctor
```

`このシェルの PATH に Nix が入っていない` と出る場合の原因:

- Nix の初期化スクリプト `nix-daemon.sh` は、環境変数 `__ETC_PROFILE_NIX_SOURCED` があると「読み込み済み」とみなして何もせずに抜けます。PATH に Nix が入っているかは確かめません。
- シェルから `open` で起動した GUI アプリ（Raycast など）は、この変数を引き継ぎます。そのアプリから起動したターミナル（cmux など）にも伝わりますが、PATH は既定値に戻っています。
- その結果、ターミナル内のシェルはすべて Nix の初期化を飛ばします。

直し方:

- そのシェルだけ直す:

  ```bash
  unset __ETC_PROFILE_NIX_SOURCED && . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
  ```

- 根本的に直す: ターミナルと、それを起動したアプリ（Raycast など）を Finder / Spotlight から起動し直す。再起動やログインし直しでも直ります。

`config/mac/.zprofile` は、PATH に Nix が無ければこの変数を外してから `nix-daemon.sh` を読むので、
この設定が入っていれば新しいターミナルでは再発しません。
また、makefile の `nix` を使うターゲット（`make build` / `make nix-sync` など）は、PATH に `nix` が無ければ
`/nix/var/nix/profiles/default/bin/nix` を使うので、この状態でも動きます。

---

### 2) Flakes の有効化

このリポジトリでは `flake.nix` を使うため、Nix の experimental features を有効にします。

- ユーザー単位で設定する場合:

```bash
mkdir -p /etc/nix
${EDITOR:-vi} /etc/nix/nix.conf
```

- 以下を追記してください。

```conf
experimental-features = nix-command flakes
```

- 確認します。

```bash
nix flake --help
nix develop --help
```

> 補足: ユーザー単位で設定したい場合は `~/.config/nix` に同じ設定を書きます。
```bash
~/.config/nix
${EDITOR:-vi} ~/.config/nix/nix.conf
```

---
### 3) dotfiles 用ツールを Nix profile に追加する

このリポジトリでは、`make` / `perl` / `uv` / `gh` / `codex` / `tmux` / `ghtkn` / Omnigent などのセットアップや日常作業に必要な CLI ツールを `dotfiles-tools` として定義しています。
macOS の CLI と Ghostty は、`dotfiles-tools` に追加して Nix 側で管理します。その他の GUI アプリは必要に応じて Homebrew で管理できます。

`dotfiles-tools` の中身は環境によって変わります。`nix/flake.nix` で次のどれに追加するかを選んでください。

| リスト | 入る環境 | 例 |
| --- | --- | --- |
| `commonTools` | Mac / Linux サーバーの両方 | `codex`, `gh`, `tmux`, `uv` |
| `darwinTools` | Mac のみ | 手元の作業でだけ使う CLI |
| `linuxTools` | Linux サーバーのみ | サーバー運用でだけ使う CLI |

`codex` は nixpkgs のソースビルドではなく、公式リリースのビルド済みバイナリを `nix/codex-source.json` で版と SHA-256 を固定して使います。`Update pinned Nix packages` workflow が毎週月曜に最新の安定版を確認し、更新 PR を作ります。更新 PR を merge したら、手元で `make codex` を実行すると、`git pull --ff-only` で merge 済みの `nix/codex-source.json` を取り込み、Nix ビルドを確認してから `dotfiles-tools` の profile を更新します（main ブランチで実行してください）。

`dotfiles-tools` を Nix profile に追加すると、通常の shell からこれらのコマンドを使えるようになります。

```bash
cd ~/dotfiles
git pull
```

既存の `dotfiles-tools` が profile に入っている場合、同じものを何度も `nix profile add` すると重複することがあります。  
そのため、先に既存の `dotfiles-tools` を削除してから追加します。

```bash
nix profile list
```

`packages.x86_64-linux.dotfiles-tools` や `dotfiles-tools` が表示されている場合は、`Name` を指定して削除します。

例:

```bash
nix profile remove nix-1
```

複数ある場合は、まとめて削除します。

```bash
nix profile remove nix-1 nix-2 nix-3
```

その後、`dotfiles-tools` を追加します。

```bash
nix profile add ./nix#dotfiles-tools
```

追加後、通常の shell で以下が使えることを確認します。

```bash
hash -r
uv --version
make --version
perl --version
gh --version
tmux -V
ghtkn --version
omnigent --version
omni --version
modal --version
```

これで、毎回 `nix develop` に入らなくても、通常の shell から `uv` / `make` / `perl` / `gh` / `tmux` / `ghtkn` / `omnigent` が使えるようになります。

Omnigent は Python 3.12 上の `omnigent[databricks,modal]` としてバージョンと依存を固定しています。`omnigent` と短縮名の `omni` に加え、Modal の認証などに使う `modal` コマンドも profile に追加されます。Omnigent の更新は `omni upgrade` ではなく、`nix/omnigent/pyproject.toml` のバージョンを変更して lock file を更新した後、`dotfiles-tools` を profile に入れ直してください。

Omnigent とその実行要件（Node.js 22 / tmux、Linux では bubblewrap）だけを追加する場合は、個別 package も利用できます。

```bash
nix profile add ./nix#omnigent
```

---

### 4) セットアップの実行

`dotfiles-tools` を Nix profile に追加した後は、通常の shell で `make setup` を実行できます。

```bash
cd ~/dotfiles
make setup
source ~/.zprofile  # PATH などを現在の shell に反映（macOS）
```

`make` は子プロセスとして実行されるため、`make setup` の中で `source ~/.zprofile` を実行しても、実行元の shell の環境には反映されません。macOS で `.zprofile` を更新した場合は、`make setup` の後に `source ~/.zprofile` を実行してください。新しいターミナルを開いても反映されます。

zsh では `dotlink` でシェル設定の構文を確認してから `make os` でリンクを更新し、`.zprofile` と `.zshrc` を現在のシェルに読み込めます。既存ファイルは `make os` により `back-up/` に退避されます。`rz` は `.zshrc`、`rzp` は `.zprofile`、`rzz` は両方を構文確認して読み込みます。`make os` は `.vimrc` もリンクし、既存ファイルは退避します。

`make setup` は Nix のユーザー設定もリンクします。

```text
~/.config/nix/nix.conf -> ~/dotfiles/.config/nix/nix.conf
```

Nix の設定だけを適用する場合は、次を実行します。

```bash
make nix
```

`make setup` は ghtkn の設定もリンクします。

```text
~/.config/ghtkn/ghtkn.yaml -> ~/dotfiles/.config/ghtkn/ghtkn.yaml
```

ghtkn の設定だけを適用する場合は、次を実行します。

```bash
make ghtkn
```

macOS で ghtkn agent をログイン時に裏で起動する方法は [ghtkn agent の常駐](./docs/ghtkn-agent.md) を参照してください。

`make setup` は 1Password の SSH エージェントを使う設定も入れます。

```text
~/.ssh/config.d/1password.conf -> ~/dotfiles/.config/ssh/1password.conf
```

`~/.ssh/config` にはホスト名など公開したくない情報があるため、dotfiles では管理しません。
書き換えるのは次の 2 点だけで、何度実行しても結果は同じです。

- `Include ~/.ssh/config.d/*.conf` の行が無ければ、先頭に 1 行だけ足します。すでにあれば何もしません。
- 以前 `~/.ssh/config` に直接書かれた、中身が 1Password の `IdentityAgent` だけの `Host *` ブロックは取り除きます（同じ設定が `1password.conf` に入るため）。ほかの設定を含むブロックには触りません。

書き換える前に `~/.ssh/config.before-dotfiles.<日時>` へバックアップを取ります。
`1password.conf` は 1Password のソケットがあるときだけ有効になるので、1Password が無いマシンでは何も変わりません。
秘密鍵は 1Password の中にあり、設定ファイルに書くのはソケットのパスだけです。

SSH の設定だけを適用する場合は、次を実行します。

```bash
make ssh
```

反映されたかは次で確認できます（`identityagent` に 1Password のソケットが表示されます）。

```bash
ssh -G github.com | grep -i identityagent
```

#### Neovim / LazyVim と lazygit

`dotfiles-tools` に Neovim と lazygit が含まれます。`make setup` または
`make lazyvim` で LazyVim の設定を `~/.config/lazyvim` にリンクし、次で起動します。

```bash
NVIM_APPNAME=lazyvim nvim  # zsh では `lv` でも起動できます
lazygit
```

LazyVim は初回起動時にプラグインをダウンロードします。起動後に `:LazyHealth` で
環境を確認できます。Vim は引き続き `.vimrc`、通常の `nvim` は既存の Neovim 設定を
使います。`XDG_CONFIG_HOME` が絶対パスならリンク先もその配下です。既存の
`lazyvim` ディレクトリは上書きせず、セットアップがエラーで停止します。
設定は [LazyVim Starter](https://github.com/LazyVim/starter) の
`803bc181d7c0d6d5eeba9274d9be49b287294d99` を基にしています。

#### メニューバーと Oh My Zsh を試す

macOS では Hidden Bar と SketchyBar も `dotfiles-tools` に含まれます。
Hidden Bar は `open ~/.nix-profile/Applications/'Hidden Bar.app'` で起動できます。
SketchyBar は、時計だけの最小設定を指定して手動起動できます。

```bash
sketchybar --config ~/dotfiles/.config/sketchybar/sketchybarrc
```

停止するには実行したターミナルで Ctrl-C を押します。詳細は
[公式のセットアップ](https://felixkratz.github.io/SketchyBar/setup) を参照してください。

Oh My Zsh はインストールのみで、現在の `.zshrc` は変更しません。別の zsh で試すには
`zsh -f` を実行し、その中で次を入力します。終了は `exit` です。

```zsh
export ZSH="$HOME/.nix-profile/share/oh-my-zsh"
ZSH_THEME=robbyrussell
plugins=(git)
source "$ZSH/oh-my-zsh.sh"
```

このシェルでは Oh My Zsh のテーマと git エイリアスが使われます。常用する場合は、
現在のプロンプトと重複するエイリアスを見比べてから `.zshrc` に取り入れてください。

#### ghtkn の認証

ghtkn v0.4.0 以降は、device flow を開始するのは `ghtkn auth` だけです。`ghtkn get` / `ghtkn exec` / Git credential helper は device flow を自動では開始しないため、先に `ghtkn auth` で認証してから使います。

```bash
ghtkn auth ari-show/none
```

`ghtkn.yaml` の `clipboard.enable: true` により、`ghtkn auth` が表示する one-time code は自動でクリップボードにコピーされます。表示されたコードを、自分で `ghtkn auth` を実行したときだけ GitHub の画面に貼り付けてください（身に覚えのないコードは入力しないこと）。

#### Codex sandbox での利用

`ghtkn.yaml` の `backend.type: agent` により、トークンは ghtkn agent（Unix socket `~/.cache/ghtkn/agent.sock`）が保持します。Codex の sandbox は既定でこの socket への接続を拒否するため、`~/.codex/config.toml` に次の permission profile を追加します（`~/.codex` は dotfiles 管理外なので手で追記します。`~` は展開されないので絶対パスで書くこと）。

```toml
default_permissions = "ghtkn"

[features]
network_proxy = true

[permissions.ghtkn]
extends = ":workspace"
description = "Workspace profile plus the ghtkn agent socket."

[permissions.ghtkn.network]
enabled = true

[permissions.ghtkn.network.unix_sockets]
"/Users/<you>/.cache/ghtkn/agent.sock" = "allow"

# ghtkn 自体には不要だが、トークンを使う gh / git には必要
[permissions.ghtkn.network.domains]
"github.com" = "allow"
"api.github.com" = "allow"
```

agent は sandbox の外で動かすので、Codex を起動する前に自分の shell で起動・unlock しておきます（`unlock` はパスフレーズを求めるため、コーディングエージェント経由では実行しないこと）。

```bash
ghtkn agent start
ghtkn agent unlock
```

設定が効いているかは、モデルを呼ばずに sandbox 内でコマンドを実行する `codex sandbox` で確認できます。

```bash
codex sandbox -- ghtkn agent status
```

---

### 5) GitHub 上の flake から直接 profile に追加する場合

ローカルの `~/dotfiles/nix/flake.nix` ではなく、GitHub 上の flake を直接使う場合は以下を実行します。

```bash
nix profile add "github:ShotaArima/dotfiles?dir=nix#dotfiles-tools" --no-write-lock-file --refresh
```

ただし、すでに `dotfiles-tools` が profile に入っている場合は、先に削除してください。

```bash
nix profile list
nix profile remove <Name>
```

例:

```bash
nix profile remove nix-1
nix profile add "github:ShotaArima/dotfiles?dir=nix#dotfiles-tools" --no-write-lock-file --refresh
```

> 補足: `nix profile add` は「既存の package を自動で置き換える」コマンドではありません。
> 同じ `dotfiles-tools` を何度も追加すると profile に重複することがあるため、更新したい場合は既存の entry を削除してから追加してください。

すでに profile に入っている `dotfiles-tools` を新しい lock で入れ直すだけなら、削除と追加を繰り返す代わりに `nix profile upgrade <Name>` が使えます（ローカル flake の場合は `make nix-update` / `make nix-sync`、詳細は [docs/mac.md](./docs/mac.md) の「3. Nix 管理のツールを更新する」）。

```bash
nix profile upgrade nix --refresh
```

## 更新を手元に反映する

```bash
git pull
make setup     # 設定ファイルのリンク
make nix-sync  # Nix のツールを入れ直す
```

うまく動かなくなったら `make rollback` で Nix のツールを 1 つ前に戻せます。

## セットアップ方式の使い分け

| 方法 | 用途 |
|---|---|
| `nix develop ./nix` | 一時的に dotfiles 用の開発環境へ入る |
| `nix develop ./nix -c make setup` | 開発シェルに入らずセットアップだけ実行する |
| `nix profile install ...#dotfiles-tools` | `make` や `perl` を普段の profile に入れて使う |
| ホストの `make` / `perl` を使う | Nix を使わず従来通り実行する |

## 補足: dotfiles-tools の取得方法について

`nix profile add "github:ShotaArima/dotfiles?dir=nix#dotfiles-tools"` は、GitHub Actions でビルド済みの成果物を直接取得するコマンドではありません。

このコマンドは GitHub 上の `nix/flake.nix` を取得し、そこに定義された `dotfiles-tools` を手元の Nix で評価して profile に追加します。

`dotfiles-tools` に含まれる `uv` / `gnumake` / `perl` などは、利用可能であれば Nix の binary cache から取得されます。取得できない場合はローカルでビルドされます。

CI ではビルド成果物を保存していません。`dotfiles-tools` がビルドできるかは、`check` / `check-macos` workflow の `make check` で Linux と macOS の両方について確認しています。

GitHub Actions でビルドした成果物を配布したい場合は、別途 binary cache や artifact を用意し、`nix copy` などで closure を取り込む構成にします。

## ドキュメント

各ツール・OS ごとの詳細な手順は [docs/README.md](./docs/README.md) にまとめています。

- [macOS セットアップ](./docs/mac.md) — クローンから `make setup`、複数端末間での更新手順
- [Ghostty](./docs/ghostty/installing/README.md) — インストールと設定リンク
- [WezTerm](./.config/wezterm/README.md) — 設定の構成とリンク手順
- [herdr エージェントオーケストレーション](./docs/herdr/agent-orchestration.md) — AI エージェントの自動運用
