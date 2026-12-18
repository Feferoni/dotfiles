return {
    'tpope/vim-commentary',
    'tpope/vim-surround',
    {
        -- Neovim 0.13 has built-in multicursor (see :help multicursor), so the
        -- plugin is only needed on older versions
        'mg979/vim-visual-multi',
        cond = function() return vim.fn.has('nvim-0.13') == 0 end,
    },
    'tpope/vim-fugitive',
    'wsdjeg/vim-fetch',
}
