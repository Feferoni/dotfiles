-- nvim-treesitter `main` branch (the rewrite). The old `master` branch only
-- supports Neovim <= 0.11 and breaks highlighting on newer versions.
-- Needs tree-sitter-cli >= 0.26.1 on PATH to build parsers.
local ensure_installed = {
    "bash",
    "python",
    "javascript",
    "typescript",
    "rust",
    "cmake",
    "cpp",
    "c",
    "go",
    "gomod",
    "gowork",
    "gosum",
    "lua",
    "vim",
    "vimdoc",
    "query",
    "markdown",
    "markdown_inline",
}

return {
    'nvim-treesitter/nvim-treesitter',
    branch = 'main',
    lazy = false,
    build = ':TSUpdate',
    config = function()
        local ts = require('nvim-treesitter')
        local function has_cli()
            return vim.fn.executable('tree-sitter') == 1
        end

        if has_cli() then
            ts.install(ensure_installed)
        end

        local available = {}
        for _, lang in ipairs(ts.get_available()) do
            available[lang] = true
        end

        -- Languages answered "Never" are kept here across sessions. Delete a
        -- line from this file (or run :TSInstall <lang>) to undo.
        local never_file = vim.fn.stdpath('data') .. '/treesitter-never-install'
        local never = {}
        if vim.fn.filereadable(never_file) == 1 then
            for _, l in ipairs(vim.fn.readfile(never_file)) do
                never[l] = true
            end
        end

        local not_now = {} -- declined for this session only
        local waiting = {} -- lang -> buffers waiting on a prompt or an install

        local function start_waiting(lang)
            for _, buf in ipairs(waiting[lang] or {}) do
                if vim.api.nvim_buf_is_valid(buf) then
                    pcall(vim.treesitter.start, buf, lang)
                end
            end
            waiting[lang] = nil
        end

        local warned_no_cli = false

        local function prompt_install(lang, buf)
            if never[lang] or not_now[lang] then
                return
            end
            if not has_cli() then
                if not warned_no_cli then -- once per session, not per filetype
                    warned_no_cli = true
                    vim.schedule(function()
                        vim.notify(
                            ('tree-sitter is not installed, cannot install the "%s" parser. '
                                .. 'Install: cargo install --locked tree-sitter-cli'):format(lang),
                            vim.log.levels.WARN)
                    end)
                end
                return
            end
            if waiting[lang] then -- already asking / installing for this language
                table.insert(waiting[lang], buf)
                return
            end
            waiting[lang] = { buf }

            -- Schedule so the prompt doesn't fire in the middle of opening the file
            vim.schedule(function()
                vim.ui.select({ 'Yes', 'Not now', 'Never' }, {
                    prompt = ('Install treesitter parser for "%s"?'):format(lang),
                }, function(choice)
                    if choice == 'Yes' then
                        ts.install(lang):await(vim.schedule_wrap(function()
                            start_waiting(lang)
                        end))
                        return
                    end
                    waiting[lang] = nil
                    if choice == 'Never' then
                        never[lang] = true
                        vim.fn.writefile({ lang }, never_file, 'a')
                    else -- 'Not now' or dismissed with <Esc>
                        not_now[lang] = true
                    end
                end)
            end)
        end

        vim.api.nvim_create_autocmd('FileType', {
            group = vim.api.nvim_create_augroup('feferoni_treesitter', { clear = true }),
            callback = function(args)
                local lang = vim.treesitter.language.get_lang(args.match)
                if not lang then
                    return
                end

                -- Highlighting is done by Neovim itself; start it if the parser and
                -- its highlight queries are installed. (vim.treesitter.start alone
                -- can "succeed" without them, giving no highlighting.)
                -- Look for the query file directly: vim.treesitter.query.get caches
                -- a miss, which would keep highlighting off after an auto-install.
                local has_parser = pcall(vim.treesitter.language.add, lang)
                local has_query = #vim.api.nvim_get_runtime_file(
                    'queries/' .. lang .. '/highlights.scm', false) > 0
                if has_parser and has_query then
                    pcall(vim.treesitter.start, args.buf, lang)
                    return
                end

                -- Replacement for the old `auto_install = true`, but asks first:
                -- parsers are compiled C code loaded into Neovim.
                if available[lang] then
                    prompt_install(lang, args.buf)
                end
            end,
        })
    end,
}
