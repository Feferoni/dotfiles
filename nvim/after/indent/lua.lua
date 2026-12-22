-- Buffer-local, so these don't become the defaults for other files. Scheduled to
-- run after the other indent settings
local buf = vim.api.nvim_get_current_buf()
vim.schedule(function()
    if not vim.api.nvim_buf_is_valid(buf) then
        return
    end
    vim.bo[buf].tabstop = 4
    vim.bo[buf].shiftwidth = 4
    vim.bo[buf].softtabstop = 4
    vim.bo[buf].expandtab = true
    vim.bo[buf].cindent = true
end)

vim.b.did_indent = 1
