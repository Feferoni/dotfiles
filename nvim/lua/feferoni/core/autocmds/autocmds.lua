---@diagnostic disable-next-line: missing-fields
vim.api.nvim_create_autocmd('TextYankPost', {
    desc = 'Highlight when yanking (copying) text',
    group = vim.api.nvim_create_augroup('kickstart-highlight-yank', { clear = true }),
    callback = function()
        vim.highlight.on_yank()
    end,
})

-- Prevent snippet placeholder replacements from overwriting the unnamed register
local select_reg_group = vim.api.nvim_create_augroup('preserve-reg-in-select', { clear = true })
vim.api.nvim_create_autocmd("ModeChanged", {
    group = select_reg_group,
    pattern = "*:s",
    callback = function()
        vim.g._sel_reg = vim.fn.getreg('"')
        vim.g._sel_reg_type = vim.fn.getregtype('"')
    end,
})
vim.api.nvim_create_autocmd("ModeChanged", {
    group = select_reg_group,
    pattern = "s:*",
    callback = function()
        vim.schedule(function()
            if vim.g._sel_reg then
                vim.fn.setreg('"', vim.g._sel_reg, vim.g._sel_reg_type)
            end
        end)
    end,
})

-- Don't continue a comment when pressing <CR> in insert mode (r) or o/O in
-- normal mode (o). This has to be a FileType autocmd: many filetype plugins
-- set 'formatoptions' themselves, so a plain `vim.opt` in set.lua gets reset.
vim.api.nvim_create_autocmd('FileType', {
    desc = 'Do not auto-continue comments on <CR>, o or O',
    group = vim.api.nvim_create_augroup('feferoni-no-comment-continue', { clear = true }),
    callback = function()
        vim.opt_local.formatoptions:remove({ 'r', 'o' })
    end,
})

---@diagnostic disable-next-line: missing-fields
vim.api.nvim_create_autocmd({ "BufWritePre" }, {
    pattern = { "*" },
    callback = function()
        -- Trailing spaces mean something here: a line break in Markdown, and
        -- unchanged or removed content in a patch
        if vim.tbl_contains({ "markdown", "diff" }, vim.bo.filetype) then
            return
        end
        local save_cursor = vim.fn.getpos(".")
        vim.cmd([[%s/\s\+$//e]])
        vim.fn.setpos(".", save_cursor)
    end,
})
