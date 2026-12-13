return {
    "neovim/nvim-lspconfig",
    dependencies = {
        "hrsh7th/cmp-nvim-lsp",
        { "folke/lazydev.nvim", ft = "lua", opts = {} },
        { "b0o/SchemaStore.nvim", lazy = true },
    },
    config = function()
        require("flow.lsp-ui").setup()
        vim.api.nvim_create_user_command("LspInfo", "checkhealth vim.lsp", { force = true })
        vim.lsp.config("*", { capabilities = require("cmp_nvim_lsp").default_capabilities() })

        vim.lsp.config("pyright", {
            before_init = function(_, config)
                config.settings.python.pythonPath = require("flow.project").python(config.root_dir)
            end,
        })
        local js = {
            preferences = {
                includeCompletionsForModuleExports = true,
                includeCompletionsWithInsertText = true,
                includeCompletionsWithSnippetText = true,
            },
            updateImportsOnFileMove = { enabled = "always" },
            suggest = { autoImports = true, completeFunctionCalls = true },
        }
        vim.lsp.config("vtsls", {
            filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact", "vue", "svelte" },
            settings = {
                typescript = js,
                javascript = vim.deepcopy(js),
                vtsls = {
                    autoUseWorkspaceTsdk = true,
                    experimental = { completion = { enableServerSideFuzzyMatch = true } },
                },
            },
        })
        vim.lsp.config("nil_ls", {
            root_markers = { { "flake.nix", "shell.nix", ".git" } },
            settings = { ["nil"] = { formatting = { command = { "alejandra" } } } },
        })
        vim.lsp.config("lua_ls", {
            settings = { Lua = {
                runtime = { version = "LuaJIT" },
                workspace = { checkThirdParty = false },
                completion = { callSnippet = "Replace" },
            } },
        })
        vim.lsp.config("phpantom_lsp", {
            cmd = { "phpantom_lsp" },
            filetypes = { "php", "blade" },
            root_markers = { { ".phpantom.toml", "composer.json" }, ".git" },
        })
        vim.lsp.config("c3_ls", {
            cmd = { "c3_ls" },
            filetypes = { "c3" },
            root_markers = { { "project.json", "manifest.json" }, ".git" },
        })
        vim.lsp.config("clangd", {
            cmd = { "clangd", "--query-driver=/nix/store/*/bin/clang*,/nix/store/*/bin/gcc,/nix/store/*/bin/g++" },
        })
        require("flow.lsp.schemas").setup()
        vim.lsp.enable({
            "pyright", "vtsls", "nil_ls", "lua_ls", "phpantom_lsp", "gopls", "c3_ls",
            "yamlls", "jsonls", "dockerls", "helm_ls", "clangd", "texlab",
        })
    end,
}
