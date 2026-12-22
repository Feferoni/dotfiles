return {
    cmd = {
        "arduino-language-server",
        "-clangd", "/home/doomlord/bin/clangd",
        "-clangd-flags", "-Wno-gnu" -- Pass flags to clangd
    },
    filetypes = { "arduino" }
}
