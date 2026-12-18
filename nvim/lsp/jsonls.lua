return {
    cmd = { "vscode-json-language-server", "--stdio" },
    root_markers = { ".git" },
    provideFormatter = true,
    files = { "json", "jsonc" },
    single_file_support = true,
}
