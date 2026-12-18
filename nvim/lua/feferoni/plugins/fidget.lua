return {
    'j-hui/fidget.nvim',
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
