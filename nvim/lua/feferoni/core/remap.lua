vim.g.mapleader = " "

-- Toggle wrap lines
vim.keymap.set("n", "<F6>", ":set wrap!<cr>", { noremap = true, silent = true })
vim.keymap.set('n', '<esc>', "<cmd>nohl<CR>", { noremap = true, silent = true })

-- Move selected block, auto indent if moved to inside a if block
vim.keymap.set("v", "J", ":m '>+1<CR>gv=gv")
vim.keymap.set("v", "K", ":m '<-2<CR>gv=gv")

-- Move line below to end of current line
vim.keymap.set("n", "J", "mzJ`z")

-- Let search terms stay in the middle of screen
vim.keymap.set("n", "n", "nzzzv")
vim.keymap.set("n", "N", "Nzzzv")

-- deletes the currently marked thing to the void register, then copies the new thing into that, will keep the old copy buffer after the delete
vim.keymap.set("x", "<leader>p", [["_dP]])

-- deletes the currently marked thing, and puts it into void register. Keeping the old copy buffer after the delete
vim.keymap.set({ "n", "v" }, "<leader>d", [["_d]])

-- Esc clears search highlighting and any extra multicursors (what the default
-- <C-L> does, but <C-L> is used for window navigation)
vim.keymap.set("n", "<Esc>", function()
    vim.cmd.nohlsearch()
    vim.api.nvim_buf_clear_namespace(0, vim.api.nvim_create_namespace("nvim.multicursor"), 0, -1)
end, { desc = "Clear search highlight and multicursors" })

-- Native multicursor (Neovim 0.13+). Older versions use vim-visual-multi.
-- Follow mode is on by default, so motions (0, w, $, ...) move every cursor.
-- Toggle it per buffer with q=. The built-in Q switches it off, so cursors can
-- be placed one by one with the main cursor moving on its own; the Ctrl+Down /
-- Ctrl+Up mappings below turn it back on.
if vim.fn.has("nvim-0.13") == 1 then
    vim.o.follow = true
    -- Ctrl+Down / Ctrl+Up: add a cursor here and move the main cursor down / up.
    -- A failing j/k would abort the rest of the mapping (so follow mode would
    -- stay off), hence the check for the last / first line.
    vim.keymap.set("n", "<C-Down>", function()
        return vim.fn.line(".") < vim.fn.line("$") and "1Qj1q=" or "1Q1q="
    end, { expr = true, desc = "Add a multicursor and move down" })
    vim.keymap.set("n", "<C-Up>", function()
        return vim.fn.line(".") > 1 and "1Qk1q=" or "1Q1q="
    end, { expr = true, desc = "Add a multicursor and move up" })
end

-- Diagnostic keymaps
vim.keymap.set('n', 'gp', function()
    vim.diagnostic.goto_prev();
    -- vim.diagnostic.jump({ count = -1 })
end)
vim.keymap.set('n', 'gn', function()
    vim.diagnostic.goto_next();
    -- vim.diagnostic.jump({ count = 1 })
end)

vim.keymap.set("n", "<leader>e", function()
    for _, win in ipairs(vim.api.nvim_list_wins()) do
        local config = vim.api.nvim_win_get_config(win)
        if config.relative ~= "" then -- it's a floating window
            vim.api.nvim_set_current_win(win)
            return
        end
    end
    local _, win = vim.diagnostic.open_float({ focusable = true })
    if win then vim.api.nvim_set_current_win(win) end
end)
vim.keymap.set('n', '<leader>ql', vim.diagnostic.setloclist)
vim.keymap.set('n', '<leader>qh', vim.diagnostic.setqflist)

-- Lsp keymaps
vim.keymap.set("n", "<leader>f", vim.lsp.buf.format)

vim.keymap.set("n", "<leader>j", "<cmd>lnext<CR>zz")
vim.keymap.set("n", "<leader>k", "<cmd>lprev<CR>zz")
vim.keymap.set("n", "<leader><down>", "<cmd>cnext<CR>zz")
vim.keymap.set("n", "<leader><up>", "<cmd>cprev<CR>zz")

-- Move half page down/up while keeping cursor in the middle
vim.keymap.set("n", "<C-d>", "<C-d>zz")
vim.keymap.set("n", "<C-u>", "<C-u>zz")
-- ctrl + c to escape insert mode
vim.keymap.set("i", "<C-c>", "<Esc>")

-- replace word your on
-- replace word your on
vim.keymap.set("n", "<leader>sr", [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]],
    { desc = '[S]earch and [R]eplace current word without confirmation' })
vim.keymap.set("n", "<leader>SR", [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gc<Left><Left><Left>]],
    { desc = '[S]earch and [R]eplace current word with confirmation' })
vim.keymap.set("v", "<leader>sr", [["hy:%s/<C-r>h/<C-r>h/gI<left><left><left>]],
    { desc = '[S]earch and [R]eplace current selection without confirmation' })
vim.keymap.set("v", "<leader>SR", [["hy:%s/<C-r>h/<C-r>h/gc<left><left><left>]],
    { desc = '[S]earch and [R]eplace current selection with confirmation' })

-- makes current file executable
vim.keymap.set("n", "<leader>x", "<cmd>!chmod +x %<CR>", { silent = true, desc = 'turn file into executable' })

-- uses telescope to check references
vim.keymap.set('n', '<leader>gr',
    function() require('telescope.builtin').lsp_references({ noremap = true, silent = true }) end)

vim.keymap.set("n", "<leader><leader>", function()
    vim.cmd("so")
    vim.print("Resourced file")
end)

local copy_text_to_clipboard = function(text)
    local command = 'printf "' .. text .. '" | xclip -selection clipboard'
    vim.fn.system(command)
end

if require("feferoni.core.user_functions.wsl_check").is_wsl() then
    vim.keymap.set({ "n", "v" }, "<leader>y", ":w !clip.exe<CR><CR>")
else
    vim.keymap.set({ "n" }, "<leader>y", [["+y]])
    vim.keymap.set({ "n", "v" }, "<leader>Y", [["+Y]])
end
vim.keymap.set({ "n", "v" }, "yy", [["+yy"]], {})
vim.keymap.set("n", "<leader>Y", [["+Y]])


vim.keymap.set("n", "<leader>cfp", function()
    local path = require('plenary.path')
    local current_file = path:new(vim.fn.expand('%:p'))
    local current_folder = tostring(current_file:parent())
    copy_text_to_clipboard(current_folder .. "/")
end, { desc = '[C]opy [F]ile [P]ath' })

vim.keymap.set("n", "<leader>mn", function() vim.cmd("ObsidianNew") end, { desc = 'Obsidian [N]ew' })
vim.keymap.set("n", "<leader>ms", function() vim.cmd("ObsidianSearch") end, { desc = 'Obsidian [S]earch' })
vim.keymap.set("n", "<leader>mw", function() vim.cmd("ObsidianWorkspace") end, { desc = 'Obsidian [W]orkspace' })
