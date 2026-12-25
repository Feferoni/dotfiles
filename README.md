# dotfiles

My personal configuration files for tmux, nvim, zsh, git and more. Made for
Linux, usually under WSL2 with zsh inside tmux.

## Setup

```sh
git clone git@github.com:Feferoni/dotfiles.git ~/git/dotfiles
cd ~/git/dotfiles
./install.sh --dry-run   # see what would happen
./install.sh
```

The script is safe to re-run.

| Flag            | What it does                                                        |
| --------------- | ------------------------------------------------------------------- |
| `-f`            | Replace files that already exist (the old one becomes `.bak.<time>`) |
| `-n, --dry-run` | Only print what would happen                                        |
| `-w, --work`    | Also set up the work profile                                        |
| `-k, --keyboards` | Also fetch the keyboard repos in `modules/keyboards/`             |

Without `-f`, anything that already exists is left alone and reported. Links
that already point into this repo, including ones left dangling after a file
was moved, are re-pointed automatically.

## What it sets up

| In the repo                               | On the machine                                   |
| ----------------------------------------- | ------------------------------------------------ |
| `shell/zshrc`, `shell/bashrc`             | `~/.zshrc`, `~/.bashrc`                          |
| `shell/profile`, `shell/zprofile`         | `~/.profile`, `~/.zprofile`                      |
| `git/gitconfig`                           | `~/.gitconfig`                                   |
| `tmux/tmux.conf`                          | `~/.tmux.conf`                                   |
| `nvim/`                                   | `~/.config/nvim`                                 |
| `linux/hypr/`                             | `~/.config/hypr/`                                |
| `linux/waybar/style.css`                  | `~/.config/waybar/style.css`                     |
| `linux/waybar/config.jsonc`               | `~/.config/waybar/config.jsonc`                  |
| `linux/fuzzel/fuzzel.ini`                 | `~/.config/fuzzel/fuzzel.ini`                    |
| `linux/mako/config`                       | `~/.config/mako/config`                          |
| `modules/tinted-theming/tinted-shell`     | `~/.config/tinted-shell`                         |
| `kitty/kitty.conf`, `ghostty/config`      | `~/.config/kitty/`, `~/.config/ghostty/`         |
| `python/yapf/style`                       | `~/.config/yapf/style`                           |
| `search/ignore`                           | `~/.config/fd/ignore`, `~/.config/ripgrep/ignore`|
| `copilot/settings.json`                   | `~/.copilot/settings.json`                       |
| `claude/*`                                | `~/.claude/*`, entry by entry                    |
| `tmux-pane-tree` (from its submodule)     | `bin/` in this repo, which is on `PATH`          |
| `linux/x11/*`                             | `~/.Xmodmap`, `~/.xbindkeysrc`, `~/.xinitrc`     |
| `windows/windows-terminal/settings.json`  | Windows Terminal's `LocalState/settings.json`    |

Everything is a symlink except the Windows Terminal settings, which are copied
because Windows can't reliably follow a link into WSL. Windows Terminal
rewrites that file when settings are changed in its UI, so copy it back into
the repo after doing that. `~/.claude` is never linked as a whole, since it also
holds credentials and history.

Tools that aren't installed (kitty, ghostty and the X11 tools) are skipped.
The script also clones oh-my-zsh and the tmux plugin manager, and installs the
tmux plugins if a tmux server is running.

## Keyboards

`./install.sh -k` fetches the firmware repos into `modules/keyboards/` as
shallow clones. They are skipped otherwise.

- `lily58-zmk`: ZMK config for the wireless Lily58. GitHub Actions builds the
  firmware on push. Edit the keymap with
  [Keymap Editor](https://nickcoutsos.github.io/keymap-editor/) using its file
  system source (Chrome), then commit and push here.
- `qmk_firmware`: QMK fork. The keymap is in `keyboards/lily58/keymaps/olle/`.
  Building needs QMK's own submodules: `make git-submodule`.

`./build-keyboards.sh [zmk|qmk]` builds the firmware into `build/keyboards/`
using containers (`sudo apt install podman`). `-u` updates ZMK first.

## Work profile

`./install.sh -w` links `work/zshrc.work` to `~/.zshrc.work` and
`work/gitconfig-work` to `~/.gitconfig-work`, and creates `~/git-work/`. It asks
for the work email and saves it in `~/.gitconfig-work.local`, which stays out of
this repo.

Log in to the work GitHub account once:

```sh
GH_CONFIG_DIR=~/.config/gh-work gh auth login
```

- Repos under `~/git-work/` use the work email and, over HTTPS, the work
  account. SSH remotes still use your SSH key.
- `work` opens a work shell, `exit` leaves it. It has its own `gh` login, zsh
  history, Neovim shada and Copilot home (`~/.copilot-work`), shows `WORK` in the tmux status bar, and blocks the
  programs in `work_blocked`.
- It needs `dbus-run-session`.

With the work profile installed, typing `claude` under `~/git-work/` is refused
in any shell, and `claude/settings.json` denies Claude Code access to
`~/git-work/` and the work logins.

This guards against mix-ups only. Both profiles are the same Linux user.

## Things the script only checks

It does not install these, it prints how to get any that are missing:

- Command line tools the configs use: `zsh tmux nvim git fzf python3 clang gh fd rg jq`
- Language servers Neovim starts (`nvim/lsp/`): clangd, bash-language-server,
  vscode-json-language-server, pyright, gopls, cmake-language-server,
  lua-language-server, marksman, zls and intellij-server (Kotlin)

## Not linked by the script

- Notes live in `~/notes`, not in this repo: `<leader>mn` new note, `<leader>ms` search, `<leader>mt` open tasks.
- `windows/KeyRebinds.ahk`: AutoHotkey script, run it from Windows.
- `cmake/CMakeUserPresets.json`: user presets with a hidden `default` that exports `compile_commands.json`; copy it into a project that needs it.
