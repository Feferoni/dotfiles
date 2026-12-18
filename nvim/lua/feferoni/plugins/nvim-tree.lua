return {
    'nvim-tree/nvim-tree.lua',
    dependencies = { 'nvim-tree/nvim-web-devicons', },
    config = function()
        local tree = require('nvim-tree')

        vim.g.loaded_netrw = 1
        vim.g.loaded_netrwPlugin = 1

        vim.keymap.set("n", "<leader>et", function()
            vim.cmd("NvimTreeFindFileToggle")
        end)

        -- Staging, committing or checking out outside nvim (lazygit, a shell, ...)
        -- changes .git, which the file watchers don't see, so refresh the tree
        -- and its git icons when nvim regains focus.
        vim.api.nvim_create_autocmd('FocusGained', {
            group = vim.api.nvim_create_augroup('feferoni-nvim-tree-refresh', { clear = true }),
            callback = function()
                local api = require('nvim-tree.api')
                if api.tree.is_visible() then
                    api.tree.reload()
                end
            end,
        })

        tree.setup({
            view = {
                number = true,
                relativenumber = true,
                width = 50,
                float = {
                    quit_on_focus_loss = true,
                },
            },
            renderer = {
                group_empty = true,
            },
            filters = {
                dotfiles = false,
                git_clean = false,
                exclude = { ".gitignore" },
                custom = { "^\\.git", "^\\.cache" },
            },
            git = {
                enable = true,
                ignore = false,
                show_on_dirs = true,
                disable_for_dirs = {},
                -- git status is killed after this long, and git is turned off
                -- after 5 timeouts, which leaves the icons stale
                timeout = 2000,
            },
            update_focused_file = {
                enable = true,
                update_root = false,
                ignore_list = {},
            },
            filesystem_watchers = {
                enable = true,
                debounce_delay = 50,
                ignore_dirs = {},
            },
            on_attach = function(bufnr)
                local api = require("nvim-tree.api")
                api.config.mappings.default_on_attach(bufnr)
                vim.keymap.del("n", "s", { buffer = bufnr })
                vim.keymap.del("n", "S", { buffer = bufnr })
                -- vim.keymap.del("n", "f", { buffer = bufnr })
                -- vim.keymap.del("n", "F", { buffer = bufnr })
            end
        })
    end
}
