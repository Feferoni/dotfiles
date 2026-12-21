vim.loader.enable()

-- One shada file (history, registers, marks) per tmux pane, kept apart for the
-- work shell
local tmux_pane = os.getenv('TMUX_PANE')
local profile = os.getenv('WORK_PROFILE') and 'work' or 'main'
local suffix = tmux_pane and ('-' .. tmux_pane:gsub('%%', '')) or ''
vim.o.shadafile = vim.fn.stdpath('state') .. '/shada/' .. profile .. suffix .. '.shada'

local log_path = vim.lsp.log.get_filename()
if vim.uv.fs_stat(log_path) then
    io.open(log_path, "w"):close()
end

require("feferoni.core")
require("feferoni.lazy")
