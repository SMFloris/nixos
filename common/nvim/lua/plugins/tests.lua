return {
    "nvim-neotest/neotest",
    dependencies = {
        "nvim-neotest/nvim-nio",
        "nvim-lua/plenary.nvim",
        "nvim-treesitter/nvim-treesitter",
        "nvim-neotest/neotest-python",
        "fredrikaverpil/neotest-golang",
        "nvim-neotest/neotest-jest",
    },
    cmd = "Neotest",
    keys = {
        { "<leader>Tn", function() require("neotest").run.run() end, desc = "Test nearest" },
        { "<leader>Tf", function() require("neotest").run.run(vim.fn.expand("%:p")) end, desc = "Test file" },
        { "<leader>Tl", function() require("neotest").run.run_last() end, desc = "Repeat test" },
        { "<leader>Ts", function() require("neotest").summary.toggle() end, desc = "Test summary" },
        { "<leader>To", function() require("neotest").output.open({ enter = true }) end, desc = "Test output" },
    },
    config = function()
        require("neotest").setup({
            adapters = {
                require("neotest-python")({ python = require("flow.project").python }),
                require("neotest-golang")({ runner = "go" }),
                require("neotest-jest"),
            },
        })
    end,
}
