# トークンを使う ghtkn コマンドの前に agent の状態を確かめ、
# 止まっていれば起動し、ロック中ならパスフレーズの入力を促す。docs/ghtkn-agent.md を参照。
#
# パスフレーズを入力できる端末でだけ動く。スクリプトや AI エージェントからの実行では
# 何もせず、ghtkn 自身のエラーに任せる。
ghtkn() {
    if [[ "$1" == (get|exec|auth) && "$2" != (-h|--help) \
        && "${GHTKN_BACKEND:-agent}" == agent && -t 0 && -t 2 ]]; then
        # stdout は $(ghtkn get) などで使われるので、表示はすべて stderr に出す。
        _ghtkn_agent_ready >&2 || return
    fi
    command ghtkn "$@"
}

_ghtkn_agent_ready() {
    local state
    state="$(command ghtkn agent status 2>&1)"
    if [[ "$state" == *"not running"* ]]; then
        if [[ "$OSTYPE" != darwin* ]]; then
            print -r -- "ghtkn agent is not running. Start it with: ghtkn agent start"
            return 1
        fi
        if ! launchctl kickstart "gui/$UID/com.dotfiles.ghtkn-agent" 2>/dev/null; then
            print -r -- "ghtkn agent is not enabled. Run: make -C ~/dotfiles ghtkn-agent"
            return 1
        fi
        repeat 50; do
            state="$(command ghtkn agent status 2>&1)"
            [[ "$state" == *"not running"* ]] || break
            sleep 0.1
        done
        if [[ "$state" == *"not running"* ]]; then
            print -r -- "ghtkn agent did not start. See ~/Library/Logs/ghtkn-agent.log"
            return 1
        fi
    fi
    [[ "$state" == *"running but locked"* ]] || return 0
    command ghtkn agent unlock
}
