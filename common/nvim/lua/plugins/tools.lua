return {
    {
        "stevearc/conform.nvim",
        event = "BufWritePre",
        cmd = "ConformInfo",
        keys = {
            { "<leader>lf", require("flow.format").format, mode = { "n", "x" }, desc = "Format buffer or selection" },
        },
        opts = require("flow.format").options,
    },
    {
        "mfussenegger/nvim-lint",
        lazy = true,
        init = function()
            local linters = { sh = "shellcheck", bash = "shellcheck", dockerfile = "hadolint" }
            vim.api.nvim_create_autocmd({ "FileType", "BufWritePost" }, {
                callback = function(ev)
                    local tool = linters[vim.bo[ev.buf].filetype]
                    if tool and vim.bo[ev.buf].buftype == "" then
                        vim.api.nvim_buf_call(ev.buf, function() require("lint").try_lint(tool) end)
                    end
                end,
            })
        end,
    },
}
