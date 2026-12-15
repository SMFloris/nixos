-- Run with nvim --headless -l ~/.config/nvim/lsp_check.lua
local failed = false
local function check(group, tools, prefix)
    for _, name in ipairs(tools) do
        local path = vim.fn.exepath(name)
        local managed = path ~= "" and (not prefix or path == prefix .. "/bin/" .. name)
        local result = path == "" and "missing" or path
        if path ~= "" and not managed then result = result .. " (outside Neonix)" end
        io.stdout:write(("%-8s %-22s %s\n"):format(group, name, result))
        failed = failed or not managed
    end
end

local profile = assert(vim.env.NEONIX_PROFILE, "Launch through Neonix")
check("LSP", {
    "clangd", "nil", "lua-language-server", "pyright-langserver", "vtsls",
    "yaml-language-server", "gopls", "phpantom_lsp", "c3_ls", "helm_ls",
    "docker-langserver", "texlab", "vscode-json-language-server",
}, profile)
check("Tool", {
    "alejandra", "black", "c3fmt", "python", "c3c", "dlv", "go",
    "stylua", "prettier", "gofmt", "goimports", "shellcheck", "hadolint", "pytest",
    "latexmk", "latexindent", "pdflatex", "git", "lazygit", "rg", "fd",
    "tree-sitter", "curl", "tar", "gzip", "cc", "trash", "wl-copy", "wl-paste", "lcodex",
}, profile)
check("Conduit", { "acpx", "codex-acp", "codex" }, assert(vim.env.NPM_CONFIG_PREFIX))
check("Runtime", { "node", "npm" })
if failed then os.exit(1) end
