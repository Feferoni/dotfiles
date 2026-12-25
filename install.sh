#!/usr/bin/env bash
#
# Sets up the dotfiles on this machine. Safe to re-run.
#
#   ./install.sh            do it
#   ./install.sh -f         also replace files that already exist
#   ./install.sh --dry-run  only print what would happen
#   ./install.sh -w         also set up the work profile (-w or --work)
#   ./install.sh -k         also fetch the keyboard repos (-k or --keyboards)
#
# Symlinks that already point somewhere inside this repo (including ones left
# broken after a file was moved here) are re-pointed automatically.
# Without -f, anything else already present is left alone and reported. With
# -f it is replaced; the old file is moved to <name>.bak.<timestamp>.

set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
STAMP="$(date +%Y%m%d-%H%M%S)"
DRY_RUN=false
FORCE=false
WORK=false
KEYBOARDS=false

for arg in "$@"; do
    case "$arg" in
        -n|--dry-run) DRY_RUN=true ;;
        -f|--force) FORCE=true ;;
        -w|--work) WORK=true ;;
        -k|--keyboards) KEYBOARDS=true ;;
        -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
        *) echo "Unknown argument: $arg" >&2; exit 1 ;;
    esac
done

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '  \033[32m✓\033[0m %s\n' "$*"; }
warn() { printf '  \033[33m!\033[0m %s\n' "$*"; }

run() {
    if $DRY_RUN; then
        printf '  [dry-run] %s\n' "$*"
    else
        "$@"
    fi
}

# link <source inside repo> <target path>
link() {
    local src="$DOTFILES/$1" dst="$2"

    if [ ! -e "$src" ]; then
        warn "missing in repo, skipping: $1"
        return
    fi

    # -ef also matches when a parent directory of dst is a symlink into the repo,
    # so dst is src itself. Replacing that would leave a link to itself.
    if [ "$dst" -ef "$src" ]; then
        ok "$dst"
        return
    fi

    # One of our own links, pointing at an old location in the repo: re-point it
    if [ -L "$dst" ]; then
        local old
        old="$(readlink "$dst")"
        case "$old" in
            "$DOTFILES"|"$DOTFILES"/*)
                run ln -sfn "$src" "$dst"
                ok "$dst -> $src (re-pointed from $old)"
                return ;;
        esac
    fi

    if [ -e "$dst" ] || [ -L "$dst" ]; then
        if ! $FORCE; then
            warn "$dst already exists, skipping (use -f to replace it)"
            return
        fi
        warn "replacing $dst (old one moved to $dst.bak.$STAMP)"
        run mv "$dst" "$dst.bak.$STAMP"
    fi
    run mkdir -p "$(dirname "$dst")"
    run ln -s "$src" "$dst"
    ok "$dst -> $src"
}

# link_if_cmd <command> <source inside repo> <target path>
link_if_cmd() {
    if command -v "$1" >/dev/null 2>&1; then
        link "$2" "$3"
    else
        warn "$1 not installed, skipping $3"
    fi
}

# clone_if_missing <url> <dir>
clone_if_missing() {
    if [ -d "$2" ]; then
        ok "$2 already present"
    else
        run git clone --depth 1 "$1" "$2"
    fi
}

###############################################################################
info "Submodules"
run git -C "$DOTFILES" submodule sync --recursive
run git -C "$DOTFILES" submodule update --init --recursive
ok "submodules initialised"

# The keyboard repos are large and only needed where the keyboards are edited, so
# .gitmodules has "update = none" for them and the command above skips them.
# fetch_keyboard <name> <branch>
fetch_keyboard() {
    local path="modules/keyboards/$1"
    if [ -e "$DOTFILES/$path/.git" ]; then
        ok "$path"
        return
    fi
    # --checkout overrides "update = none". No --recursive: QMK's own submodules
    # are only needed to build it (make git-submodule).
    run git -C "$DOTFILES" submodule update --init --checkout --depth 1 "$path"
    # Leave it on a branch, so that keymap changes can be committed and pushed
    run git -C "$DOTFILES/$path" switch "$2"
    ok "$path"
}

if $KEYBOARDS; then
    info "Keyboards"
    fetch_keyboard lily58-zmk main
    fetch_keyboard qmk_firmware master
fi

###############################################################################
info "Shell"
link shell/zshrc  "$HOME/.zshrc"
link shell/bashrc "$HOME/.bashrc"
link shell/profile "$HOME/.profile"
link shell/zprofile "$HOME/.zprofile"

###############################################################################
info "git / tmux"
link git/gitconfig  "$HOME/.gitconfig"
link tmux/tmux.conf "$HOME/.tmux.conf"

###############################################################################
if $WORK; then
    info "Work profile"
    link work/zshrc.work     "$HOME/.zshrc.work"
    link work/gitconfig-work "$HOME/.gitconfig-work"
    work_local="$HOME/.gitconfig-work.local"
    if email="$(git config -f "$work_local" user.email 2>/dev/null)"; then
        ok "work email: $email"
    else
        email=""
        if ! $DRY_RUN && [ -t 0 ]; then
            read -rp "  Work email for commits: " email
        fi
        if [ -n "$email" ]; then
            git config -f "$work_local" user.email "$email"
            ok "work email saved to $work_local"
        else
            warn "no work email, work commits would use the personal one. Set it: git config -f $work_local user.email <email>"
        fi
    fi
    # work() points COPILOT_HOME here, so it needs the same settings
    link_if_cmd copilot copilot/settings.json "$HOME/.copilot-work/settings.json"
    run mkdir -p "$HOME/git-work"
    ok "$HOME/git-work"
fi

###############################################################################
info "Neovim"
link nvim "$CONFIG/nvim"

###############################################################################
info "Theming"
# zshrc/bashrc source tinted-shell from ~/.config/tinted-shell
link modules/tinted-theming/tinted-shell "$CONFIG/tinted-shell"

###############################################################################
info "Terminals"
# Link only the config file, not the directory, so files the terminals
# generate (like kitty's current-theme.conf) stay out of the repo.
link_if_cmd kitty   kitty/kitty.conf "$CONFIG/kitty/kitty.conf"
link_if_cmd ghostty ghostty/config   "$CONFIG/ghostty/config"

###############################################################################
info "Windows Terminal (WSL only)"
# Copied, not linked: Windows can't reliably follow a symlink into WSL. The
# terminal also rewrites the file when settings are changed in its UI, so copy
# it back into the repo (windows/windows-terminal/settings.json) after doing so.
if grep -qi microsoft /proc/version 2>/dev/null && command -v cmd.exe >/dev/null 2>&1; then
    win_home="$(cd /mnt/c 2>/dev/null && cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null | tr -d '\r')"
    wt_dir=""
    if [ -n "$win_home" ]; then
        wt_dir="$(wslpath -u "$win_home")/AppData/Local/Packages/Microsoft.WindowsTerminal_8wekyb3d8bbwe/LocalState"
    fi
    wt_src="$DOTFILES/windows/windows-terminal/settings.json"
    wt_dst="$wt_dir/settings.json"
    if [ -z "$wt_dir" ] || [ ! -d "$wt_dir" ]; then
        warn "Windows Terminal settings folder not found, skipping"
    elif [ -f "$wt_dst" ] && cmp -s "$wt_src" "$wt_dst"; then
        ok "$wt_dst (already up to date)"
    elif [ -e "$wt_dst" ] && ! $FORCE; then
        warn "$wt_dst differs from the repo copy, skipping (use -f to replace it)"
    else
        if [ -e "$wt_dst" ]; then
            warn "replacing $wt_dst (old one moved to $wt_dst.bak.$STAMP)"
            run mv "$wt_dst" "$wt_dst.bak.$STAMP"
        fi
        run cp "$wt_src" "$wt_dst"
        ok "$wt_dst copied from windows/windows-terminal/settings.json"
    fi
else
    ok "not running under WSL, skipping"
fi

###############################################################################
info "X11 (native Linux only)"
link_if_cmd xmodmap  linux/x11/Xmodmap    "$HOME/.Xmodmap"
link_if_cmd xbindkeys linux/x11/xbindkeysrc "$HOME/.xbindkeysrc"
link_if_cmd startx   linux/x11/xinitrc    "$HOME/.xinitrc"

###############################################################################
info "GNOME settings"
# Not files that can be linked, so they are set on each run.
# Skipped without a desktop session, where gsettings changes may not be saved.
if [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ] && [[ "${XDG_CURRENT_DESKTOP:-}" == *GNOME* ]]; then
    # Do Not Disturb: notifications are only listed under the clock
    run gsettings set org.gnome.desktop.notifications show-banners false
    ok "do not disturb on"
    # Workspaces: Ctrl+Shift+H/L switches, with Alt added it takes the window
    # along. The default arrow shortcuts keep working.
    wm=org.gnome.desktop.wm.keybindings
    run gsettings set $wm switch-to-workspace-left  "['<Control><Alt>Left', '<Control><Shift>h']"
    run gsettings set $wm switch-to-workspace-right "['<Control><Alt>Right', '<Control><Shift>l']"
    run gsettings set $wm move-to-workspace-left    "['<Shift><Control><Alt>Left', '<Control><Shift><Alt>h']"
    run gsettings set $wm move-to-workspace-right   "['<Shift><Control><Alt>Right', '<Control><Shift><Alt>l']"
    ok "workspace shortcuts"
else
    ok "not in a GNOME session, skipping"
fi

###############################################################################
info "Hyprland"
link_if_cmd Hyprland linux/hypr/hyprland.conf "$CONFIG/hypr/hyprland.conf"
link_if_cmd hyprlock linux/hypr/hyprlock.conf "$CONFIG/hypr/hyprlock.conf"
link_if_cmd hypridle linux/hypr/hypridle.conf "$CONFIG/hypr/hypridle.conf"
link_if_cmd waybar   linux/waybar/style.css   "$CONFIG/waybar/style.css"
link_if_cmd waybar   linux/waybar/config.jsonc "$CONFIG/waybar/config.jsonc"
link_if_cmd fuzzel   linux/fuzzel/fuzzel.ini  "$CONFIG/fuzzel/fuzzel.ini"
link_if_cmd mako     linux/mako/config        "$CONFIG/mako/config"
# hyprland.conf sources this, and reports an error if it is missing
if command -v Hyprland >/dev/null 2>&1 && [ ! -e "$CONFIG/hypr/local.conf" ]; then
    run mkdir -p "$CONFIG/hypr"
    run touch "$CONFIG/hypr/local.conf"
fi

###############################################################################
info "mise"
# Global tools (usage, for mise's shell completion).
link_if_cmd mise mise/config.toml "$CONFIG/mise/config.toml"

###############################################################################
info "Python"
link_if_cmd yapf python/yapf/style "$CONFIG/yapf/style"

###############################################################################
info "fd / ripgrep ignore file"
# One list of paths to skip (build output, caches, ...) shared by both tools.
link_if_cmd fd search/ignore "$CONFIG/fd/ignore"
link_if_cmd rg search/ignore "$CONFIG/ripgrep/ignore"

###############################################################################
info "Copilot CLI"
# Only settings.json: the rest of ~/.copilot holds logins, history and sessions.
link_if_cmd copilot copilot/settings.json "$HOME/.copilot/settings.json"

###############################################################################
info "Claude Code"
# Link each entry in claude/ (settings.json, CLAUDE.md, keybindings.json,
# agents/, commands/, skills/, ...) into ~/.claude one by one. ~/.claude itself
# also holds credentials, history and session data, so it must not be linked
# as a whole.
for entry in "$DOTFILES"/claude/* "$DOTFILES"/claude/.[!.]*; do
    [ -e "$entry" ] || continue
    name="$(basename "$entry")"
    # ~/.claude/skills also holds skills Claude syncs itself: link our skills one by one
    [ "$name" = skills ] && continue
    link "claude/$name" "$HOME/.claude/$name"
done
for entry in "$DOTFILES"/claude/skills/*; do
    [ -d "$entry" ] || continue
    name="$(basename "$entry")"
    link "claude/skills/$name" "$HOME/.claude/skills/$name"
done
# statusline.sh parses the JSON Claude Code sends it with jq
if command -v jq >/dev/null 2>&1; then
    ok "jq"
else
    warn "jq not found, the Claude Code statusline needs it. Install: sudo apt install jq"
fi

###############################################################################
info "Scripts in bin/"
# bin/ is on PATH (see shell/), so only scripts from elsewhere need a link there
link modules/tmux/tmux-pane-tree/tmux-pane-tree   "$DOTFILES/bin/tmux-pane-tree"

###############################################################################
info "oh-my-zsh"
clone_if_missing https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"

###############################################################################
info "tmux plugin manager"
TPM_DIR="$CONFIG/tmux/plugins/tpm"
clone_if_missing https://github.com/tmux-plugins/tpm "$TPM_DIR"
if [ -x "$TPM_DIR/bin/install_plugins" ]; then
    # install_plugins needs a tmux server to read the config from
    if tmux info >/dev/null 2>&1; then
        run "$TPM_DIR/bin/install_plugins" >/dev/null && ok "tpm plugins installed"
    else
        warn "no tmux server running; press prefix + I inside tmux to install plugins"
    fi
fi

###############################################################################
info "Checking for tools the configs use"
for cmd in zsh tmux nvim git fzf python3 clang gh fd rg; do
    if command -v "$cmd" >/dev/null 2>&1; then
        ok "$cmd"
    else
        warn "$cmd not found"
    fi
done

# nvim-treesitter builds parsers with it (see nvim/lua/feferoni/plugins/treesitter.lua)
TS_MIN=0.26.1
TS_INSTALL="cargo install --locked tree-sitter-cli"
if command -v tree-sitter >/dev/null 2>&1; then
    ts_version="$(tree-sitter --version | awk '{print $2}')"
    if [ "$(printf '%s\n' "$TS_MIN" "$ts_version" | sort -V | head -n1)" = "$TS_MIN" ]; then
        ok "tree-sitter $ts_version"
    else
        warn "tree-sitter $ts_version is older than $TS_MIN. Install: $TS_INSTALL"
    fi
else
    warn "tree-sitter not found. Install: $TS_INSTALL"
fi

###############################################################################
# Neovim starts these from nvim/lsp/*.lua. Nothing is installed here, only
# checked, because each one comes from a different package manager.
info "Checking for language servers Neovim uses"
check_lsp() {   # check_lsp <command> <how to install it>
    if command -v "$1" >/dev/null 2>&1; then
        ok "$1"
    else
        warn "$1 not found. Install: $2"
    fi
}
check_lsp clangd                      "sudo apt install clangd"
check_lsp bash-language-server        "npm install -g bash-language-server"
check_lsp vscode-json-language-server "npm install -g vscode-langservers-extracted"
check_lsp pyright-langserver          "npm install -g pyright"
check_lsp gopls                       "go install golang.org/x/tools/gopls@latest"
check_lsp cmake-language-server       "pipx install cmake-language-server"
check_lsp lua-language-server         "unpack a release from https://github.com/LuaLS/lua-language-server/releases into ~/.local/share/lua-language-server and put a script that runs its bin/lua-language-server in ~/.local/bin"
check_lsp marksman                    "download a release from https://github.com/artempyanykh/marksman/releases and put it on your PATH"
check_lsp zls                         "download a release from https://github.com/zigtools/zls/releases and put it on your PATH"
check_lsp intellij-server             "unpack the standalone archive from https://github.com/Kotlin/kotlin-lsp/releases and symlink its bin/intellij-server into ~/.local/bin"

echo
info "Done.$($DRY_RUN && echo ' (dry run, nothing changed)')"
