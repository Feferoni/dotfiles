function registerTextWrapperBinding(keymap, wrap_word)
    vim.keymap.set('n', keymap, function()
        vim.cmd('normal! "zyiw')
        local word = vim.fn.getreg('z')
        vim.cmd('normal! diw')
        vim.api.nvim_put({ wrap_word .. '(' .. word .. ')' }, 'c', false, false)
    end, { buffer = true, silent = true })

    vim.keymap.set('x', keymap, function()
        vim.cmd('normal! "zy')
        local text = vim.fn.getreg('z')
        vim.cmd('normal! gvd')
        vim.api.nvim_put({ wrap_word .. '(' .. text .. ')' }, 'c', false, false)
    end, { buffer = true, silent = true })
end

-- Replaces the region [from, to) (0-based row/col, `to` exclusive) with
-- `prefix <$1> infix text suffix` as a LuaSnip snippet, so the cursor lands in
-- the <type> placeholder. <M-l> jumps out behind the closing paren.
local function expandWrappedSnippet(prefix, infix, suffix, lines, from, to)
    local ls = require('luasnip')
    local t = ls.text_node
    local i = ls.insert_node

    local snip = ls.snippet("", {
        t(prefix), i(1), t(infix), t(lines), t(suffix), i(0),
    })

    ls.snip_expand(snip, {
        pos = from,
        clear_region = { from = from, to = to },
    })

    -- snip_expand does not leave normal mode on its own
    vim.schedule(function() vim.cmd('startinsert') end)
end

-- Like registerTextWrapperBinding, but for templated wrappers such as
-- static_cast<T>(x): starts a snippet with the cursor in the template argument.
local function registerSnippetWrapperBinding(keymap, prefix, infix, suffix)
    vim.keymap.set('n', keymap, function()
        vim.cmd('normal! "zyiw') -- cursor moves to the start of the word
        local lines = vim.fn.getreg('z', 1, true)
        local pos = vim.api.nvim_win_get_cursor(0)
        local from = { pos[1] - 1, pos[2] }
        local to = { from[1], from[2] + #lines[1] }
        expandWrappedSnippet(prefix, infix, suffix, lines, from, to)
    end, { buffer = true, silent = true })

    vim.keymap.set('x', keymap, function()
        vim.cmd('normal! "zy') -- leaves visual mode, sets '< and '>
        local lines = vim.fn.getreg('z', 1, true)
        local start = vim.api.nvim_buf_get_mark(0, '<')
        local from = { start[1] - 1, start[2] }
        local last = #lines
        local to = { from[1] + last - 1, (last == 1 and from[2] or 0) + #lines[last] }
        expandWrappedSnippet(prefix, infix, suffix, lines, from, to)
    end, { buffer = true, silent = true })
end

vim.api.nvim_create_autocmd("FileType", {
    pattern = "cpp",
    callback = function()
        registerTextWrapperBinding("mm", "std::move")
        registerTextWrapperBinding("mf", "std::forward")
        registerSnippetWrapperBinding("mc", "static_cast<", ">(", ")")
    end,
})
