local function get_theme_path()
    -- $XDG_CONFIG_HOME if it is set and not empty, otherwise ~/.config
    local config_home = vim.env.XDG_CONFIG_HOME
    if config_home == nil or config_home == '' then
        config_home = vim.fn.expand('~/.config')
    end
    return config_home .. "/tinted-theming/set_theme.lua"
end

local function set_color_scheme()
    local theme_path = get_theme_path()

    local is_set_theme_file_readable = vim.fn.filereadable(vim.fn.expand(theme_path)) == 1 and true or false
    if is_set_theme_file_readable then
        vim.cmd("let base16colorspace=256")
        vim.cmd("source " .. theme_path)
    end

    vim.api.nvim_set_hl(0, "MatchParen", { fg = "#f0f0f0", bg = "#404040", bold = true })
    -- Transparent backgrounds. nvim_set_hl replaces a whole group, so start from
    -- the theme's definition to keep its text colour
    for _, group in ipairs({ "Normal", "NormalNC", "LineNr", "NonText", "SignColumn", "VertSplit" }) do
        local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
        hl.bg, hl.ctermbg = nil, nil
        vim.api.nvim_set_hl(0, group, hl)
    end
    vim.api.nvim_set_hl(0, "EndOfBuffer", { bg = "none", fg = "none", })
end

return {
    'tinted-theming/tinted-vim',
    priority = 1000,
    config = function()
        set_color_scheme()
    end
}
