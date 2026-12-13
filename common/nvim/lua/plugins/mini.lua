return {
    -- Mini Nvim
    {
        "echasnovski/mini.nvim",
        version = false,
        config = function()
            require("mini.ai").setup({})
            require("mini.bracketed").setup({})
            require("mini.surround").setup({
                mappings = {
                    add = "gsa",
                    delete = "gsd",
                    replace = "gsr",
                    find = "",
                    find_left = "",
                    highlight = "",
                    suffix_last = "",
                    suffix_next = "",
                },
                search_method = "cover_or_next",
            })
            vim.keymap.set("n", "gss", "gsa_", { remap = true, desc = "Surround line" })

            local jump2d = require("mini.jump2d")

            jump2d.setup({
                mappings = {
                    start_jumping = "",
                },
            })

            local function start_jump(backward)
                local ok, char = pcall(vim.fn.getcharstr)
                if not ok or char == "\027" or char == "\003" then
                    return
                end

                local cursor = vim.api.nvim_win_get_cursor(0)
                local spotter = jump2d.gen_spotter.pattern(vim.pesc(char))

                jump2d.start({
                    spotter = function(line_num, args)
                        local spots = spotter(line_num, args)
                        if line_num ~= cursor[1] then
                            return spots
                        end
                        return vim.tbl_filter(function(col)
                            if backward then
                                return col < cursor[2] + 1
                            end
                            return col > cursor[2] + 1
                        end, spots)
                    end,
                    allowed_lines = {
                        blank = false,
                        fold = false,
                        cursor_before = backward,
                        cursor_after = not backward,
                    },
                    allowed_windows = {
                        not_current = false,
                    },
                })
            end

            vim.keymap.set({ "n", "x", "o" }, "s", function() start_jump(false) end,
                { desc = "Jump forward to character" })
            vim.keymap.set({ "n", "x", "o" }, "S", function() start_jump(true) end,
                { desc = "Jump backward to character" })

            local function goto_edge_mark(first)
                local marks = require("recall.utils").sorted_global_marks()
                if #marks == 0 then
                    vim.notify("No global marks set", vim.log.levels.INFO)
                    return
                end

                local mark = first and marks[1] or marks[#marks]
                vim.cmd.normal({ "`" .. mark.char, bang = true })
            end

            vim.keymap.set("n", "]m", function() require("recall").goto_next() end, { desc = "Next mark" })
            vim.keymap.set("n", "[m", function() require("recall").goto_prev() end, { desc = "Previous mark" })
            vim.keymap.set("n", "]M", function() goto_edge_mark(false) end, { desc = "Last mark" })
            vim.keymap.set("n", "[M", function() goto_edge_mark(true) end, { desc = "First mark" })
        end,
    },
    -- Comments
    {
        'echasnovski/mini.comment',
        version = false,
        dependencies = {
            "JoosepAlviste/nvim-ts-context-commentstring",
        },
        config = function()
            -- disable the autocommand from ts-context-commentstring
            require('ts_context_commentstring').setup {
                enable_autocmd = false,
            }

            require("mini.comment").setup {
                -- tsx, jsx, html , svelte comment support
                options = {
                    custom_commentstring = function()
                        return require('ts_context_commentstring.internal').calculate_commentstring({
                                key =
                                'commentstring'
                            })
                            or vim.bo.commentstring
                    end,
                },
            }
        end
    },
    -- File explorer (this works properly with oil unlike nvim-tree)
    {
        "echasnovski/mini.files",
        config = function() require("flow.files")() end,
    },
    -- Get rid of whitespace
    {
        "echasnovski/mini.trailspace",
        event = { "BufReadPost", "BufNewFile" },
        config = function()
            local miniTrailspace = require("mini.trailspace")

            miniTrailspace.setup({
                only_in_normal_buffers = true,
            })
            vim.keymap.set("n", "<leader>cw", function() miniTrailspace.trim() end, { desc = "Erase Whitespace" })

            -- Ensure highlight never reappears by removing it on CursorMoved
            vim.api.nvim_create_autocmd("CursorMoved", {
                pattern = "*",
                callback = function()
                    require("mini.trailspace").unhighlight()
                end,
            })
        end,
    },
}
