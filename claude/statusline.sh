#!/usr/bin/env bash
#
# Claude Code status line: folder  branch*  model (effort)  context%
#
# Uses the terminal's 16 standard colours, so it follows the base16 theme.
# Claude Code passes session data as JSON on stdin; see
# https://code.claude.com/docs/en/statusline for the fields.

input="$(cat)"

if ! command -v jq >/dev/null 2>&1; then
    echo "statusline: install jq"
    exit 0
fi

dir="$(jq -r '.workspace.current_dir // .cwd // empty' <<<"$input")"
model="$(jq -r '.model.display_name // empty' <<<"$input")"
effort="$(jq -r '.effort.level // empty' <<<"$input")"
pct="$(jq -r '.context_window.used_percentage // 0' <<<"$input" | cut -d. -f1)"

blue=$'\033[34m'
magenta=$'\033[35m'
green=$'\033[32m'
yellow=$'\033[33m'
red=$'\033[31m'
dim=$'\033[2m'
reset=$'\033[0m'

out="${blue}${dir/#"$HOME"/\~}${reset}"

if branch="$(git -C "$dir" symbolic-ref --short -q HEAD 2>/dev/null ||
             git -C "$dir" rev-parse --short HEAD 2>/dev/null)"; then
    dirty=""
    [ -n "$(git -C "$dir" status --porcelain 2>/dev/null | head -1)" ] && dirty="*"
    out+="  ${magenta}${branch}${dirty}${reset}"
fi

if [ -n "$model" ]; then
    out+="  ${dim}${model}"
    [ -n "$effort" ] && out+=" (${effort})"
    out+="${reset}"
fi

if   [ "$pct" -ge 90 ]; then ctx_color="$red"
elif [ "$pct" -ge 70 ]; then ctx_color="$yellow"
else                         ctx_color="$green"
fi
out+="  ${ctx_color}${pct}% ctx${reset}"

printf '%s\n' "$out"
