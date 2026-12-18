return {
    {
        -- Commenting (gc, gcc) is built into Neovim, so the plugin is only
        -- loaded on versions older than 0.13
        'tpope/vim-commentary',
        cond = function() return vim.fn.has('nvim-0.13') == 0 end,
    },
    {
        -- Neovim 0.13 has built-in multicursor (see :help multicursor), so the
        -- plugin is only needed on older versions
        'mg979/vim-visual-multi',
        cond = function() return vim.fn.has('nvim-0.13') == 0 end,
    },
    'tpope/vim-surround',
    'tpope/vim-fugitive',
    'wsdjeg/vim-fetch',
}
