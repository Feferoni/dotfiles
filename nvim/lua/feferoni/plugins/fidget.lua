return {
    'j-hui/fidget.nvim',
    -- Neovim 0.12 has native progress messages (see core/autocmds/lsp.lua and
    -- ui2 in core/set.lua), so fidget is only needed on older versions
    cond = function() return vim.fn.has('nvim-0.12') == 0 end,
    event = "VeryLazy",
    config = function()
        require('fidget').setup({
            integration = {
                ["nvim-tree"] = {
                    enable = true,
                },
            },
            notification = {
                window = {
                    winblend = 0,
                }
            },
        })
    end
}
