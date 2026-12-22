return {
    "stevearc/conform.nvim",
    event = "VeryLazy",
    config = function()
        require("conform").setup({
            formatters = {
                -- yapf: no args here, it reads ~/.config/yapf/style (python/yapf/style
                -- in the dotfiles) unless the project has its own .style.yapf,
                -- setup.cfg or pyproject.toml
                shfmt = {
                    args = {
                        "-i", "4", -- Use 4 spaces for indentation
                        "-ci",     -- Switch cases will be indented
                        "-bn",     -- Binary ops like && and | may start a line
                        "-sr",     -- Redirect operators will be followed by a space
                    },
                },
            },
            formatters_by_ft = {
                python = { 'yapf' },
                sh = { 'shfmt' },
                bash = { 'shfmt' },
            },
            format_on_save = function(bufnr)
                -- Without a .clang-format, clangd applies LLVM style, which would
                -- reformat other people's files. <leader>f still formats them
                local ft = vim.bo[bufnr].filetype
                if (ft == 'c' or ft == 'cpp')
                    and not vim.fs.root(bufnr, { '.clang-format', '_clang-format' }) then
                    return
                end
                return { timeout_ms = 500, lsp_fallback = true }
            end,
        })

        vim.keymap.set({ 'n', 'v' }, '<leader>f', function()
            require('conform').format({
                async = true,
                lsp_fallback = true,
            })
        end, { desc = 'Format file or range (in visual mode)' })
    end
}
