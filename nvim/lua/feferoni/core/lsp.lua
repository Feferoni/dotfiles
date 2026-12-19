vim.lsp.log.set_level("error") -- debug, info, error, off

vim.diagnostic.config({
    signs = {
        text = {
            [vim.diagnostic.severity.ERROR] = ' ',
            [vim.diagnostic.severity.WARN] = ' ',
            [vim.diagnostic.severity.INFO] = ' ',
            [vim.diagnostic.severity.HINT] = ' ',
        },
    },
    underline = true,
    update_in_insert = false,
    severity_sort = true,
    virtual_text = false,
})


local lsp_configs = {}
local missing = {}

for _, f in pairs(vim.api.nvim_get_runtime_file('lsp/*.lua', true)) do
    local server_name = vim.fn.fnamemodify(f, ':t:r')
    local cmd = vim.lsp.config[server_name].cmd -- merged config (runtime files + overrides)

    local available = true
    if type(cmd) == 'table' then
        available = vim.fn.executable(cmd[1]) == 1
    end
    -- cmd is a function (e.g. rpc connect) or nil: can't check, so keep it enabled

    if available then
        table.insert(lsp_configs, server_name)
    else
        table.insert(missing, ('%s (%s)'):format(server_name, cmd[1]))
    end
end

vim.lsp.enable(lsp_configs)

if #missing > 0 then
    vim.schedule(function()
        local msg = 'LSP binaries not found, skipped: ' .. table.concat(missing, ', ')
        if vim.fn.has('nvim-0.13') == 1 then
            -- The id routes it to ui2's floating message window (core/set.lua)
            vim.api.nvim_echo({ { msg } }, true, { id = 'lsp_missing' })
        else
            vim.notify(msg, vim.log.levels.DEBUG)
        end
    end)
end

