# About my setup

- Linux, often under WSL2. Shell is zsh (oh-my-zsh), always inside tmux.
- Editor is Neovim. Terminal is kitty or ghostty when not on WSL.
- Mostly C/C++ with clang and CMake; also Python, Lua, Go and Zig.
- My dotfiles live in `~/git/dotfiles` and are symlinked into place by its
  `install.sh`. When changing a config such as `~/.zshrc`, `~/.tmux.conf` or
  `~/.config/nvim`, edit the file in the repo, not a copy, and don't replace
  a symlink with a regular file.

# How I like to work

- Don't add AI attribution (Co-Authored-By trailers, "Generated with" lines)
  to commits or pull requests.
- Commit or push only when I ask.
