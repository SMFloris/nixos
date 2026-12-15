return {
    {
        "SMFloris/conduit.nvim",
        dependencies = {
            "folke/snacks.nvim",
            {
                "MeanderingProgrammer/render-markdown.nvim",
                opts = {},
            },
        },
        opts = {
            agent = {
                name = "codex",
                type = "local",
                cmd = { "lcodex" },
                acp_cmd = { "codex-acp" },
                env = { CODEX_HOME = vim.env.HOME .. "/.codex-lemon", BROWSER = "firefox" },
            },
        },
    },
}
