-- Neovim 0.13 ships its own :Undotree (the nvim.undotree package, which also
-- toggles). The mbbill/undotree plugin is only used on older versions.
if vim.fn.has('nvim-0.13') == 1 then
    vim.keymap.set('n', '<leader>u', function()
        vim.cmd.packadd('nvim.undotree')
        vim.cmd.Undotree()
    end, { desc = 'Toggle [U]ndo tree' })
    return {}
end

return {
    'mbbill/undotree',
    event = "VeryLazy",
    config = function()
        vim.keymap.set('n', '<leader>u', vim.cmd.UndotreeToggle)
    end
}
