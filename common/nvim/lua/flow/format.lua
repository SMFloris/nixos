local M = {}

function M.options()
    local prettier = { "prettier" }
    return {
        formatters_by_ft = {
            c3 = { "c3fmt" },
            python = { "black" },
            nix = { "alejandra" },
            go = { "goimports", "gofmt" },
            lua = { "stylua" },
            javascript = prettier,
            javascriptreact = prettier,
            typescript = prettier,
            typescriptreact = prettier,
            vue = prettier,
        },
        formatters = {
            c3fmt = {
                command = "c3fmt",
                args = function(_, ctx)
                    return { "--stdin", "--stdin-filepath=" .. ctx.filename, "--stdout" }
                end,
            },
            black = {
                command = function(_, ctx)
                    local root = vim.fs.root(ctx.dirname, { ".venv", "pyproject.toml", ".git" })
                    local python = require("flow.project").python(root)
                    local black = vim.fs.joinpath(vim.fs.dirname(python), "black")
                    return vim.fn.executable(black) == 1 and black or "black"
                end,
            },
        },
        format_on_save = function(buf)
            local enabled = vim.b[buf].format_on_save
            if enabled == nil then enabled = vim.g.format_on_save end
            if enabled then
                return { timeout_ms = 2000, lsp_format = "fallback" }
            end
        end,
    }
end

function M.format()
    require("conform").format({ async = true, lsp_format = "fallback" })
end

return M
