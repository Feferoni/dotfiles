-- Neovim 0.12+ shows progress with its own progress messages
-- (:help progress-message, ui2 is enabled in core/set.lua). Older versions use
-- fidget.nvim, which also handles the server's own progress by itself.
local native_progress = vim.fn.has('nvim-0.12') == 1

-- Reports a language server attaching to a buffer, until its first diagnostics
-- arrive (or 5 seconds have passed)
local function native_attach_progress(client, buf)
    if client.name == "cmake" then return end

    local filename = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":t")
    local progress = {
        kind = 'progress',
        source = client.name,
        title = 'Attaching',
        status = 'running',
    }
    progress.id = vim.api.nvim_echo({ { filename } }, false, progress)

    local finished = false
    local function finish(title, text)
        if finished then return end
        finished = true
        progress.title = title
        progress.status = 'success'
        progress.percent = 100
        vim.api.nvim_echo({ { text } }, false, progress)
    end

    if not client:supports_method('textDocument/publishDiagnostics') then
        finish('Attaching', filename .. " - successfully")
        return
    end

    vim.api.nvim_create_autocmd('DiagnosticChanged', {
        buffer = buf,
        once = true,
        callback = function() finish('Diagnostics', filename .. " - ready") end,
    })

    vim.defer_fn(function() finish('Attaching', filename .. " - ready") end, 5000)
end

-- Same thing with fidget.nvim, for versions before 0.12
local function fidget_attach_progress(client, buf)
    if client.name == "cmake" then return end

    local filename = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":t")

    local handle = require("fidget").progress.handle.create({
        title = "Attaching",
        message = filename .. " - successfully",
        lsp_client = { name = client.name },
    })

    if not client:supports_method('textDocument/publishDiagnostics') then
        handle:finish()
        return
    end

    local finished = false
    vim.api.nvim_create_autocmd('DiagnosticChanged', {
        buffer = buf,
        once = true,
        callback = function()
            if finished then return end
            finished = true
            handle.title = "Diagnostics"
            handle.message = filename .. " - ready"
            handle:finish()
        end,
    })

    vim.defer_fn(function()
        if finished then return end
        finished = true
        handle.message = filename .. " - ready"
        handle:finish()
    end, 5000)
end

local lsp_attach_progress = native_progress and native_attach_progress or fidget_attach_progress

-- Work the server reports itself (indexing, loading the workspace, ...)
if native_progress then
    local lsp_progress_titles = {}
    vim.api.nvim_create_autocmd('LspProgress', {
        desc = 'Show language server progress as native progress messages',
        group = vim.api.nvim_create_augroup('feferoni-lsp-progress', { clear = true }),
        callback = function(ev)
            local client = vim.lsp.get_client_by_id(ev.data.client_id)
            local token = ev.data.params.token
            local value = ev.data.params.value
            local key = ev.data.client_id .. '.' .. tostring(token)

            if value.kind == 'begin' then
                lsp_progress_titles[key] = value.title
            end
            local done = value.kind == 'end'

            vim.api.nvim_echo({ { value.message or (done and 'done' or '') } }, false, {
                id = 'lsp.' .. key,
                kind = 'progress',
                source = client and client.name or 'lsp',
                title = value.title or lsp_progress_titles[key],
                status = done and 'success' or 'running',
                percent = value.percentage,
            })

            if done then
                lsp_progress_titles[key] = nil
            end
        end,
    })
end

-- Save all files once a rename has been applied. vim.lsp.buf.rename() returns
-- before the server has answered, so saving right after it is too early
local apply_rename = vim.lsp.handlers['textDocument/rename']
vim.lsp.handlers['textDocument/rename'] = function(err, result, ...)
    apply_rename(err, result, ...)
    if result and not err then
        vim.cmd('wa')
    end
end

vim.api.nvim_create_autocmd('LspAttach', {
    desc = 'Sets up keybinds for when a file is attached to a LSP',
    group = vim.api.nvim_create_augroup('UserLspConfig', {}),
    callback = function(args)
        vim.bo[args.buf].omnifunc = 'v:lua.vim.lsp.omnifunc'
        local opts = { buffer = args.buf }

        local client = vim.lsp.get_client_by_id(args.data.client_id)

        lsp_attach_progress(client, args.buf)

        if client:supports_method('textDocument/foldingRange') then
            local win = vim.api.nvim_get_current_win()
            vim.wo[win][0].foldexpr = 'v:lua.vim.lsp.foldexpr()'
        end

        local nmap = function(mode, keys, func, desc)
            if desc then
                desc = 'LSP: ' .. desc
                opts.desc = desc
            end

            vim.keymap.set(mode, keys, func, opts)
        end

        nmap('n', 'nn', vim.lsp.buf.rename, '[N]ew[N]ame (Rename)')

        nmap('n', '<leader>ca', vim.lsp.buf.code_action, '[C]ode [A]ction')
        nmap('n', 'gd', vim.lsp.buf.definition, '[G]oto [D]efinition')
        nmap('n', 'gi', vim.lsp.buf.implementation, '[G]oto [I]mplementation')
        nmap('n', '<leader>i', function()
            vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ 0 }), { 0 })
        end, 'Toggle [I]nlay hints')
        nmap('n', 'sr', function()
            local client = vim.lsp.get_clients({ bufnr = 0 })[1]
            if not client then
                vim.notify("No LSP client attached", vim.log.levels.WARN)
                return
            end
            local params = vim.lsp.util.make_position_params(0, client.offset_encoding)
            params.context = { includeDeclaration = true }
            local results = vim.lsp.buf_request_sync(0, 'textDocument/references', params, 5000)
            local has_results = false
            if results then
                for _, res in pairs(results) do
                    if res.result and #res.result > 0 then
                        has_results = true
                        break
                    end
                end
            end
            if not has_results then
                vim.notify("No references found", vim.log.levels.INFO)
                return
            end
            require('telescope.builtin').lsp_references({ include_current_line = true })
        end, '[S]earch [R]eferences')
        nmap('v', 'sr', function()
            vim.cmd('normal! "hy')
            opts = {}
            opts.default_text = vim.fn.getreg('h')
            opts.include_current_line = true
            require('telescope.builtin').lsp_references(opts)
        end, '[S]earch [R]eferences')

        nmap('n', '<leader>ss', require('telescope.builtin').lsp_document_symbols, '[S]search [S]ymbols')
        nmap('v', '<leader>ss', function()
            vim.cmd('normal! "hy')
            opts = {}
            opts.default_text = vim.fn.getreg('h')
            require('telescope.builtin').lsp_document_symbols(opts)
        end, '[S]search [S]ymbols')

        nmap('n', '<leader>D', vim.lsp.buf.type_definition, 'Type [D]efinition')
        nmap('n', '<leader>ws', require('telescope.builtin').lsp_dynamic_workspace_symbols, '[W]orkspace [S]ymbols')
        nmap('n', 'Ö', vim.lsp.buf.hover, 'Hover Documentation')
        nmap('n', '<M-ö>', vim.lsp.buf.signature_help, 'Signature Documentation')
        nmap('n', 'gD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
        nmap('n', '<leader>wa', vim.lsp.buf.add_workspace_folder, '[W]orkspace [A]dd Folder')
        nmap('n', '<leader>wr', vim.lsp.buf.remove_workspace_folder, '[W]orkspace [R]emove Folder')
        nmap('n', '<leader>wl', function()
            print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
        end, '[W]orkspace [L]ist Folders')
        nmap('n', '<leader>f', function()
            vim.lsp.buf.format { async = true }
        end, '[F]ormat file')
        nmap('n', 'gh', '<cmd>SwitchSourceHeader<cr>', '[G]oto [H]eader <-> source')
        nmap('n', 'sh', function()
            vim.cmd([[ShowHeirarchy]])
        end, '[S]how [H] <-> source')
        nmap('n', "<leader>ll", function()
            vim.cmd('edit ' .. vim.lsp.get_log_path())
        end, '[L]sp [L]og')
    end,
})
