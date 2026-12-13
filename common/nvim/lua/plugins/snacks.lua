local hooks = require("flow.picker")

return {
    -- HACK: docs @ https://github.com/folke/snacks.nvim/blob/main/docs
    {
        "folke/snacks.nvim",
        priority = 1000,
        lazy = false,
        -- NOTE: Options
        opts = {
            -- Styling for each Item of Snacks
            styles = {
                input = {
                    keys = {
                        n_esc = { "<C-c>", { "cmp_close", "cancel" }, mode = "n", expr = true },
                        i_esc = { "<C-c>", { "cmp_close", "stopinsert" }, mode = "i", expr = true },
                    },
                }
            },
            -- Snacks Modules
            notifier = {
                enabled = true,
            },
            input = {
                enabled = true,
            },
            quickfile = {
                enabled = true,
                exclude = { "latex" },
            },
            lazygit = {
                config = {
                    os = {
                        -- Keep the nvim-remote preset's terminal handling, but reuse the current tab.
                        edit = [[nvim --server "$NVIM" --remote-send "q" && nvim --server "$NVIM" --remote {{filename}}]],
                        editAtLine = [[nvim --server "$NVIM" --remote-send "q" && nvim --server "$NVIM" --remote {{filename}} && nvim --server "$NVIM" --remote-send ":{{line}}<CR>"]],
                        openDirInEditor = [[nvim --server "$NVIM" --remote-send "q" && nvim --server "$NVIM" --remote {{dir}}]],
                    },
                },
            },
            explorer = {
                enabled = true,
                replace_netrw = false,
            },
            -- HACK: read picker docs @ https://github.com/folke/snacks.nvim/blob/main/docs/picker.md
            picker = {
                enabled = true,
                config = hooks.hints,
                db = { sqlite3_path = "${pkgs.sqlite.out}/lib/libsqlite3.so" },
                sources = {
                    git_status = {
                        layout = {
                            preset = "telescope",
                            preview = true,
                        },
                        previewers = {
                            diff = {
                                style = "syntax",
                            },
                        },
                    },
                    grep = require("flow.grep").opts(),
                    grep_word = require("flow.grep").opts(),
                    grep_buffers = require("flow.grep").opts(),
                    lsp_references = {
                        include_current = true,
                        auto_confirm = false,
                        format = "filename",
                        formatters = {
                            file = { filename_first = true, min_width = 0 },
                        },
                        layout = {
                            preset = function()
                                return vim.o.columns >= 120 and "telescope" or "telescope_no_preview"
                            end,
                        },
                    },
                    lsp_symbols = {
                        tree = true,
                        keep_parents = true,
                        layout = {
                            preset = "telescope_no_preview",
                            preview = false,
                        },
                        format = function(item, picker)
                            return require("flow.symbols").format(item, picker)
                        end,
                    },
                    diagnostics_buffer = {
                        format = function(item, picker)
                            return require("flow.diagnostic-format").format(item, picker)
                        end,
                        icons = { files = { enabled = false } },
                        formatters = {
                            file = { min_width = 0 },
                            severity = { icons = true, level = false, pos = "left" },
                        },
                        layout = {
                            preset = "telescope_no_preview",
                            preview = false,
                        },
                        win = {
                            list = {
                                wo = {
                                    wrap = true,
                                    linebreak = true,
                                    breakindent = true,
                                },
                            },
                        },
                    },
                    explorer = {
                        on_show = hooks.reveal,
                        format = function(item, picker)
                            local marked = not item.dir and hooks.marked(item.file)
                            local formatted = {
                                { marked and " " or "  ", marked and "@comment.note" or nil },
                            }
                            vim.list_extend(formatted, require("snacks").picker.format.file(item, picker))
                            return formatted
                        end,
                        actions = {
                            toggle_recall_mark = hooks.toggle,
                        },
                        jump = {
                            close = true,
                        },
                        layout = {
                            preset = "telescope",
                            preview = true,
                        },
                        win = {
                            list = {
                                keys = {
                                    ["<leader>ma"] = {
                                        "toggle_recall_mark",
                                        desc = "Toggle Recall mark",
                                    },
                                },
                            },
                        },
                    },
                    files = {
                        finder = require("flow.picker.search").files,
                        args = { "-j8" },
                        matcher = {
                            frecency = true,
                            sort_empty = true,
                        },
                        format = function(item, picker)
                            local formatted = require("snacks").picker.format.file(item, picker)
                            local recent = (item.frecency or 0) >= 0.5
                            table.insert(formatted, 1, {
                                recent and "󰋚 " or "  ",
                                recent and "SnacksPickerSpecial" or nil,
                            })
                            return formatted
                        end,
                        layout = {
                            preset = function()
                                return vim.o.columns >= 120 and "telescope" or "telescope_no_preview"
                            end,
                        },
                    },
                },
                matchers = {
                    frecency = true,
                    cwd_bonus = false,
                },
                formatters = {
                    file = {
                        filename_first = false,
                        filename_only = false,
                        icon_width = 2,
                        truncate = "left",
                        min_width = 60,
                    },
                },
                on_change = function(picker, item)
                    if not (item and item.file and picker.layout and picker.layout.root:win_valid()) then
                        return
                    end

                    local path = item.file
                    if vim.startswith(path, "/") then
                        path = vim.fs.relpath(picker:cwd() or vim.fn.getcwd(), path) or path
                    end

                    pcall(vim.api.nvim_win_set_config, picker.layout.root.win, {
                        title = " " .. path .. " ",
                        title_pos = "left",
                    })
                end,
                win = {
                    preview = {
                        wo = {
                            wrap = true,
                            linebreak = true,
                            breakindent = true,
                        },
                    },
                },
                layout = {
                    -- presets options : "default" , "ivy" , "ivy-split" , "telescope" , "vscode", "select" , "sidebar"
                    -- override picker layout in keymaps function as a param below
                    preset = "telescope", -- defaults to this layout unless overidden
                    cycle = false,
                },
                layouts = {
                    select = {
                        preview = false,
                        layout = {
                            backdrop = false,
                            width = 0.95,
                            min_width = 120,
                            height = 0.5,
                            min_height = 15,
                            box = "vertical",
                            border = "rounded",
                            title = "{title}",
                            title_pos = "center",
                            { win = "input",   height = 1,          border = "bottom" },
                            { win = "list",    border = "none" },
                            { win = "preview", title = "{preview}", width = 0.6,      height = 0.4, border = "top" },
                        }
                    },
                    telescope = {
                        reverse = false,
                        layout = {
                            box = "horizontal",
                            backdrop = false,
                            width = 0.95,
                            height = 0.95,
                            border = "rounded",
                            {
                                box = "vertical",
                                { win = "input", height = 1,          border = "rounded",   title = "{title} {live} {flags}", title_pos = "center" },
                                { win = "list",  title = " Results ", title_pos = "center", border = "rounded" },
                            },
                            {
                                win = "preview",
                                title = "{preview:Preview}",
                                width = 0.50,
                                border = "rounded",
                                title_pos = "center",
                            },
                        },
                    },
                    telescope_no_preview = {
                        preview = false,
                        layout = {
                            box = "vertical",
                            backdrop = false,
                            width = 0.95,
                            height = 0.95,
                            border = "none",
                            { win = "input", height = 1, border = "rounded", title = "{title} {live} {flags}", title_pos = "center" },
                            { win = "list", title = " Results ", title_pos = "center", border = "rounded" },
                        },
                    },
                    ivy = {
                        layout = {
                            box = "vertical",
                            backdrop = false,
                            width = 0.95,
                            height = 0.5,
                            position = "bottom",
                            border = "top",
                            title = " {title} {live} {flags}",
                            title_pos = "left",
                            { win = "input", height = 1, border = "bottom" },
                            {
                                box = "horizontal",
                                { win = "list",    border = "none" },
                                { win = "preview", title = "{preview}", width = 0.5, border = "left" },
                            },
                        },
                    },
                }
            },
        },
        -- config = function()
        --     vim.notify = require("snacks.notifier").notify
        -- end,
        -- NOTE: Keymaps
        keys = {
            { "<leader><space>", hooks.resume_or_find, desc = "Resume picker or smart find" },
            { "<leader>rN", function() require("snacks").rename.rename_file() end, desc = " Fast Rename Current File" },
            { "<leader>bq", function() require("snacks").bufdelete() end, desc = "󰅖 Delete or Close Buffer (Confirm)" },

            -- Snacks Picker
            { "<leader>fb", function() require("snacks").picker.buffers() end, desc = "󰈞 Find buffers (Snacks Picker)" },
            { "<leader>ff", function() require("snacks").picker.files() end, desc = "󰈞 Find Files (Snacks Picker)" },
            { "<leader>fg", function() require("snacks").picker.git_status() end, desc = " Git Changed Files (Snacks Picker)" },
            { "<leader>fw", function() require("snacks").picker.grep() end, desc = "󰱼 Grep Word" },
            { "<leader>fc", function() require("snacks").picker.grep_word() end, desc = "󰈬 Search Visual Selection or Word", mode = { "n", "x" } },
            { "<leader>fk", function() require("snacks").picker.keymaps({ layout = "ivy" }) end, desc = " Search Keymaps (Snacks Picker)" },
            { "<leader>ls", function() require("flow.symbols").open() end, desc = "󰈬 LSP Symbols" },
            { "<leader>lw", function() require("snacks").picker.lsp_workspace_symbols() end, desc = "󰈬 LSP Workspace Symbols" },
            { "<leader>lh", "<cmd>LspClangdSwitchSourceHeader<cr>", desc = "Switch C/C++ source/header" },
            { "<leader>lca", function() vim.lsp.buf.code_action() end, desc = "󰈬 LSP Code Actions" },
            { "<leader>lcr", function() vim.lsp.buf.rename() end, desc = "󰈬 LSP Rename" },
            { "<leader>ld", require("flow.picker.diagnostics"), desc = "󰈬 LSP Diagnostics (buffer)" },
            { "<leader>lD", function() require("snacks").picker.diagnostics() end, desc = "󰈬 LSP Workspace Diagnostics" },

            { "<leader>lp", function()
                require("snacks").picker.diagnostics({ cwd = require("flow.project").root(), filter = { cwd = true } })
            end, desc = "Project diagnostics" },

            -- lsp
            { "gO", function() require("flow.symbols").open() end, desc = "LSP Symbols" },
            { "gd", function() require("snacks").picker.lsp_definitions() end, desc = "Goto Definition" },
            { "gD", function() require("snacks").picker.lsp_declarations() end, desc = "Goto Declaration" },
            { "gp", function() require("flow.parent-symbol").jump() end, desc = "Parent LSP symbol" },
            { "gr", function() require("flow.references").open() end, nowait = true, desc = "References" },
            { "gI", function() require("snacks").picker.lsp_implementations() end, desc = "Goto Implementation" },
            { "gy", function() require("snacks").picker.lsp_type_definitions() end, desc = "Goto T[y]pe Definition" },
            { "gai", function() require("flow.calls").open(true) end, desc = "C[a]lls Incoming" },
            { "gao", function() require("flow.calls").open(false) end, desc = "C[a]lls Outgoing" },

            -- Git Stuff
            { "<leader>gg", function() require("snacks").lazygit() end, desc = " Lazygit" },
            {
                "<leader>gb",
                function()
                    local history = require("flow.git-line-history")
                    require("snacks").picker.git_log_line({
                        title = "Git Line History",
                        finder = history.finder,
                        format = history.format,
                        preview = history.preview,
                        layout = { preset = "telescope", preview = true },
                        previewers = { diff = { style = "syntax" } },
                        -- Enter focuses the commit preview for reading and scrolling.
                        confirm = "focus_preview",
                    })
                end,
                desc = " Git Line History",
            },
            { "<leader>gl", function() require("snacks").lazygit.log() end, desc = "󰦻 Lazygit Logs" },
            { "<leader>gh", function() require("snacks").lazygit.log_file() end, desc = "󰦻 Lazygit File History" },
            { "<leader>gd", function() require("flow.git-review").open() end, desc = " Review Git Diff (Lazygit)" },

            -- Other Utils
            { "<leader>d", function() require("snacks").dashboard() end, desc = "󰕮 Dashboard" },
            { "<leader>e", function() require("snacks").explorer() end, desc = "File Explorer" },
            { "<leader>fh", function() require("snacks").picker.help() end, desc = "󰋖 Help Pages" },
        }
    },
    {
        "folke/todo-comments.nvim",
        keys = {
            { "<leader>ft", function() require("snacks").picker.todo_comments() end,                                          desc = "Todo" },
            { "<leader>fT", function() require("snacks").picker.todo_comments({ keywords = { "TODO", "FIX", "FIXME" } }) end, desc = "Todo/Fix/Fixme" },
        },
    },
    {
        "fnune/recall.nvim",
        branch = "main",
        config = function() require("flow.picker.marks")() end,
    }
}
