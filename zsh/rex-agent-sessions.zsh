[[ -o interactive && -n ${REX_BLOCK:-} && -x /usr/bin/python3 ]] || return
typeset -g _rex_agent_helper="$DOTFILES/rex/agent-sessions.py"
[[ -r $_rex_agent_helper ]] || return

_rex_agent_launch() {
    local agent=$1 executable
    shift
    executable=${commands[$agent]}
    if [[ -n $executable && -t 0 && -t 1 && -t 2 ]]; then
        /usr/bin/python3 "$_rex_agent_helper" launch "$agent" "$executable" "$@"
    else
        command "$agent" "$@"
    fi
}

claude() { _rex_agent_launch claude "$@"; }
codex() { _rex_agent_launch codex "$@"; }
devin() { _rex_agent_launch devin "$@"; }

typeset -gi _rex_agent_first_prompt=1
typeset -g _rex_agent_ready
_rex_agent_ready=$(/usr/bin/python3 "$_rex_agent_helper" prepare-prompt "$$") || return
[[ -n $_rex_agent_ready ]] || return

_rex_agent_prompt_open() {
    [[ $CONTEXT == start ]] || return 0
    print -r -- "$REX_BLOCK" >| "$_rex_agent_ready"
    if (( _rex_agent_first_prompt )); then
        _rex_agent_first_prompt=0
        if [[ -z ${REX_AGENT_INVOCATION:-}${CLAUDECODE:-}${CODEX_THREAD_ID:-}${CODEX_CI:-} ]]; then
            _rex_agent_restore auto
        fi
    fi
}

_rex_agent_prompt_close() {
    [[ $CONTEXT == start ]] || return 0
    : >| "$_rex_agent_ready"
}

_rex_agent_restore() {
    local resume
    [[ $CONTEXT == start && -z $BUFFER ]] || return 0
    if [[ ${1:-} == auto ]] && (( PENDING || KEYS_QUEUED_COUNT )); then
        return 0
    fi
    resume=$(/usr/bin/python3 "$_rex_agent_helper" command "$@")
    if [[ ${1:-} == auto ]] && (( PENDING || KEYS_QUEUED_COUNT )); then
        return 0
    fi
    [[ -n $resume ]] || return 0
    BUFFER=$resume
    zle accept-line
}

autoload -Uz add-zle-hook-widget
zle -N rex-agent-restore _rex_agent_restore
bindkey -M emacs $'\e[24;8~' rex-agent-restore
bindkey -M viins $'\e[24;8~' rex-agent-restore
bindkey -M vicmd $'\e[24;8~' rex-agent-restore
add-zle-hook-widget zle-line-init _rex_agent_prompt_open
add-zle-hook-widget zle-line-finish _rex_agent_prompt_close
