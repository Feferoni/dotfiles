-- JetBrains' official server (https://github.com/Kotlin/kotlin-lsp), still alpha.
-- The binary is bin/intellij-server in the standalone archive.
-- nvim-lspconfig ships a kotlin_lsp config too and, being later on the
-- runtimepath, wins where the two differ. This file is what makes
-- core/lsp.lua enable the server.
return {
    cmd = { 'intellij-server', '--stdio' },
    filetypes = { 'kotlin' },
    root_markers = {
        'settings.gradle',
        'settings.gradle.kts',
        'pom.xml',
        'build.gradle',
        'build.gradle.kts',
        'workspace.json',
    },
}
