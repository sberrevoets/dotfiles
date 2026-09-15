#!/usr/bin/env bash
set -euo pipefail

source_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null && pwd)"
claude_dir="$HOME/.claude"
codex_dir="${CODEX_HOME:-$HOME/.codex}"

die() {
    echo "Usage: $0 {install|uninstall|generate}"
    exit 1
}

link_file() {
    local src="$1"
    local dst="$2"

    # Already points to the right place — nothing to do
    if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
        echo "Already linked $dst"
        return
    fi

    # Remove whatever's in the way (stale symlink or regular file)
    if [ -L "$dst" ]; then
        rm "$dst"
    elif [ -e "$dst" ]; then
        rm -rf "$dst"
    fi

    ln -s "$src" "$dst" && echo "Linked $dst → $src"
}

unlink_file() {
    local dst="$1"

    if [ -L "$dst" ]; then
        rm "$dst"
        echo "Unlinked $dst"
    fi
}

generate_permissions() (
    mkdir -p "$source_dir/codex/rules"

    {
        echo '# Generated from allowed-commands. Run: bash agents/install.sh generate'
        jq -Rrs '
            [split("\n")[] | gsub("^\\s+|\\s+$"; "") |
                select(length > 0 and (startswith("#") | not)) |
                [scan("\\S+")] |
                "prefix_rule(pattern=[" + (map(tojson) | join(", ")) +
                    "], decision=\"allow\")"] |
            join("\n\n")
        ' "$source_dir/allowed-commands"
    } >"$source_dir/codex/rules/shared.rules"

    generated_settings="$(jq --rawfile commands "$source_dir/allowed-commands" '
        .permissions.allow = (
            [$commands | split("\n")[] | gsub("^\\s+|\\s+$"; "") |
                select(length > 0 and (startswith("#") | not)) |
                "Bash(" + . + "*)"] +
            [.permissions.allow[]? | select(startswith("Bash(") | not)]
        )
    ' "$source_dir/claude/settings.json")"
    printf '%s\n' "$generated_settings" >"$source_dir/claude/settings.json"

    echo 'Generated Codex and Claude permissions from allowed-commands.'
)

install() {
    mkdir -p "$claude_dir" "$codex_dir"

    # Generate permissions from shared allowed-commands
    generate_permissions

    # Shared: instructions
    link_file "$source_dir/INSTRUCTIONS.md" "$claude_dir/CLAUDE.md"
    link_file "$source_dir/INSTRUCTIONS.md" "$codex_dir/AGENTS.md"

    # Shared: skills
    link_file "$source_dir/skills" "$claude_dir/skills"
    link_file "$source_dir/skills" "$codex_dir/skills"

    # Claude-specific
    link_file "$source_dir/claude/hooks" "$claude_dir/hooks"
    link_file "$source_dir/claude/settings.json" "$claude_dir/settings.json"

    # Codex-specific
    link_file "$source_dir/codex/config.toml" "$codex_dir/config.toml"
    if [[ -d "$codex_dir/rules" && ! -L "$codex_dir/rules" ]]; then
        echo "Move existing Codex rules into agents/codex/rules before installing the directory link." >&2
        return 1
    fi
    link_file "$source_dir/codex/rules" "$codex_dir/rules"
}

uninstall() {
    # Shared
    unlink_file "$claude_dir/CLAUDE.md"
    unlink_file "$codex_dir/AGENTS.md"
    unlink_file "$claude_dir/skills"
    unlink_file "$codex_dir/skills"

    # Claude-specific
    unlink_file "$claude_dir/hooks"
    unlink_file "$claude_dir/settings.json"

    # Codex-specific
    unlink_file "$codex_dir/config.toml"
    unlink_file "$codex_dir/rules"
}

if [[ $# != 1 ]]; then
    die
fi

if [[ $1 == "install" ]]; then
    install
elif [[ $1 == "uninstall" ]]; then
    uninstall
elif [[ $1 == "generate" ]]; then
    generate_permissions
else
    die
fi
