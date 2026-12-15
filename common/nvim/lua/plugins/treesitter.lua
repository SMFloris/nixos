return {
    {
        "nvim-treesitter/nvim-treesitter",
        lazy = false,
        branch = "main",
        build = ":TSUpdate",
        config = function()
            local ts = require("nvim-treesitter")
            ts.setup({})
            local installation = ts.install({
                "bash", "blade", "c", "c3", "cpp", "dockerfile", "go", "gomod", "gosum",
                "gowork", "helm", "html", "javascript", "json", "latex", "markdown", "markdown_inline",
                "nix", "php", "python", "regex", "svelte", "tsx", "typescript", "vue", "yaml",
            })
            vim.api.nvim_create_autocmd("FileType", {
                callback = function(ev)
                    if vim.bo[ev.buf].buftype ~= "" then return end
                    local lang = vim.treesitter.language.get_lang(ev.match)
                    if not lang or not vim.treesitter.language.add(lang) then return end
                    vim.treesitter.start(ev.buf, lang)
                    if vim.treesitter.query.get(lang, "indents") then
                        vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
                    end
                end,
            })

            -- Retry JS and TS buffers opened while their parsers were downloading.
            local filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" }
            installation:await(function(err)
                if err then return end
                vim.schedule(function()
                    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
                        if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buftype == ""
                            and vim.tbl_contains(filetypes, vim.bo[buf].filetype) then
                            pcall(vim.treesitter.start, buf)
                        end
                    end
                end)
            end)
        end,
    },
    {
        "nvim-treesitter/nvim-treesitter-textobjects",
        branch = "main",
        opts = { select = { lookahead = true } },
        config = function(_, opts)
            require("nvim-treesitter-textobjects").setup(opts)
            local select = require("nvim-treesitter-textobjects.select")
            local move = require("nvim-treesitter-textobjects.move")
            for key, name in pairs({ f = "function", c = "class", P = "parameter" }) do
                for prefix, scope in pairs({ i = "inner", a = "outer" }) do
                    local capture = "@" .. name .. "." .. scope
                    vim.keymap.set({ "x", "o" }, prefix .. key, function()
                        select.select_textobject(capture, "textobjects")
                    end, { desc = scope .. " " .. name })
                end
            end
            vim.keymap.set({ "n", "x", "o" }, "]g", function()
                move.goto_next_start("@function.outer", "textobjects")
            end, { desc = "Next function" })
            vim.keymap.set({ "n", "x", "o" }, "[g", function()
                move.goto_previous_start("@function.outer", "textobjects")
            end, { desc = "Previous function" })
        end,
    },
}
