-- Plain Markdown notes and tasks in one folder, outside the dotfiles so they are
-- never committed with them. Tasks are lines like "- [ ] call the bank".
-- NOTES_DIR overrides the folder.
local function notes_dir()
    local dir = vim.env.NOTES_DIR or vim.fn.expand('~/notes')
    vim.fn.mkdir(dir, 'p')
    return dir
end

vim.keymap.set('n', '<leader>mn', function()
    vim.ui.input({ prompt = 'Note name: ' }, function(name)
        if not name or vim.trim(name) == '' then
            return
        end
        name = vim.trim(name):gsub('%.md$', '') .. '.md'
        local path = notes_dir() .. '/' .. name
        vim.fn.mkdir(vim.fs.dirname(path), 'p') -- the name may contain a folder
        vim.cmd.edit(vim.fn.fnameescape(path))
    end)
end, { desc = 'Notes: [N]ew (or open) note' })

vim.keymap.set('n', '<leader>ms', function()
    -- An empty search lists every non-blank line of every note, and what you type
    -- then narrows that list, fuzzily, on both file name and text
    require('telescope.builtin').grep_string({ cwd = notes_dir(), search = '', prompt_title = 'Search notes' })
end, { desc = 'Notes: [S]earch text' })

vim.keymap.set('n', '<leader>mt', function()
    require('telescope.builtin').grep_string({
        cwd = notes_dir(),
        search = [==[^\s*[-*] \[ \]]==],
        use_regex = true,
        prompt_title = 'Open tasks',
    })
end, { desc = 'Notes: open [T]asks' })
