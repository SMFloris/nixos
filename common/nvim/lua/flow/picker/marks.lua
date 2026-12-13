return function()
    local recall = require("recall")
    local utils = require("recall.utils")
    local marking = require("recall.marking")

    recall.setup({
        sign = "",
        sign_highlight = "@comment.note",

        snacks = {
            mappings = {
                unmark_selected_entry = {
                    normal = "dd",
                    insert = "<C-d>",
                },
            },
        },
    })

    local function marks_picker()
        local marks = utils.sorted_global_marks()
        local actions = {}
        local jump_keys = {}

        local function jump_to_mark(picker, mark)
            picker:close()
            vim.schedule(function()
                local file = mark.info.file
                if not file or file == "" then
                    return
                end

                vim.cmd.edit(vim.fn.fnameescape(file))
                vim.api.nvim_win_set_cursor(0, {
                    mark.info.pos[2],
                    math.max(mark.info.pos[3] - 1, 0),
                })
            end)
        end

        for _, mark in ipairs(marks) do
            local current_mark = mark
            local action = "jump_mark_" .. current_mark.char
            actions[action] = function(picker)
                jump_to_mark(picker, current_mark)
            end
            jump_keys[current_mark.char] = {
                action,
                mode = { "n" },
                nowait = true,
                desc = "Jump to mark " .. current_mark.char,
            }
        end

        actions.delete_mark = function(picker, item)
            if not item then
                return
            end
            vim.cmd("delmarks " .. item.char)
            marking.on_mark_update()
            picker:find({ refresh = true })
        end

        local delete_key = {
            "delete_mark",
            mode = { "n" },
            desc = "Delete mark",
        }
        local list_keys = vim.tbl_extend("force", {}, jump_keys, { dd = delete_key })

        require("snacks").picker.pick({
            title = "Global Marks",
            focus = "list",
            finder = function()
                local items = {}
                for _, mark in ipairs(utils.sorted_global_marks()) do
                    items[#items + 1] = {
                        char = mark.char,
                        text = mark.char .. " " .. mark.info.file,
                        pos = { mark.info.pos[2], mark.info.pos[3] },
                        file = mark.info.file,
                    }
                end
                return items
            end,
            format = function(item, picker)
                local formatted = {
                    { ("[%s]"):format(item.char), "SnacksPickerLabel" },
                    { " ", virtual = true },
                }
                vim.list_extend(formatted, require("snacks").picker.format.file(item, picker))
                return formatted
            end,
            actions = actions,
            on_show = function(picker)
                picker:focus("list")
                vim.cmd.stopinsert()
            end,
            win = {
                input = { keys = jump_keys },
                list = { keys = list_keys },
            },
        })
    end

    local function goto_nth(n)
        local marks = utils.sorted_global_marks()

        if #marks < n then
            vim.notify(
                ("No %dth Recall mark set"):format(n),
                vim.log.levels.WARN
            )
            return
        end

        local mark = marks[n].info
        local file = mark.file

        if not file or file == "" then
            return
        end

        vim.cmd.edit(vim.fn.fnameescape(file))

        vim.api.nvim_win_set_cursor(0, {
            mark.pos[2],
            math.max(mark.pos[3] - 1, 0),
        })
    end

    vim.keymap.set(
        "n",
        "<leader>mm",
        recall.goto_next,
        { silent = true, desc = " Next Mark" }
    )

    vim.keymap.set(
        "n",
        "<leader>mn",
        recall.goto_prev,
        { silent = true, desc = " Prev Mark" }
    )

    vim.keymap.set(
        "n",
        "<leader>ma",
        recall.toggle,
        { silent = true, desc = " Toggle Mark" }
    )

    vim.keymap.set(
        "n",
        "<leader>mc",
        recall.clear,
        { silent = true, desc = " Remove Marks" }
    )

    vim.keymap.set(
        "n",
        "<leader>ml",
        marks_picker,
        { silent = true, desc = " Mark List" }
    )

    vim.keymap.set(
        "n",
        "<leader>fm",
        marks_picker,
        { silent = true, desc = " Mark List" }
    )

    vim.keymap.set(
        "n",
        "<leader>mq",
        function() goto_nth(1) end,
        { silent = true, desc = "Jump to 1st Recall Mark" }
    )

    vim.keymap.set(
        "n",
        "<leader>mw",
        function() goto_nth(2) end,
        { silent = true, desc = "Jump to 2nd Recall Mark" }
    )

    vim.keymap.set(
        "n",
        "<leader>me",
        function() goto_nth(3) end,
        { silent = true, desc = "Jump to 3rd Recall Mark" }
    )

    vim.keymap.set(
        "n",
        "<leader>mr",
        function() goto_nth(4) end,
        { silent = true, desc = "Jump to 4th Recall Mark" }
    )
end
