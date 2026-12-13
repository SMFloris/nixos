local M = {}
local search = require("flow.picker.search")

-- Group matching lines by file, preserving Snacks highlighting and live search.
function M.finder(opts, ctx)
    local filter = ctx.filter
    if filter.search == "" then return function() end end
    local grep_opts = vim.tbl_extend("force", {}, opts)
    grep_opts.args = vim.list_extend({ "-j8" }, opts.args or {})
    if filter.glob and not opts.buffers then
        vim.list_extend(grep_opts.args, { "--glob", filter.glob })
    end
    local find = require("snacks.picker.source.grep").grep(grep_opts, ctx)
    return function(cb)
        local files = {}
        find(function(item)
            local group = files[item.file]
            if group == false then return end
            if not group then
                if not search.matches(item.file, filter) then
                    files[item.file] = false
                    return
                end
                local parent = {
                    text = item.file,
                    file = item.file,
                    cwd = item.cwd,
                    search_row = 0,
                }
                group = { parent = parent, rows = {} }
                files[item.file] = group
                cb(parent)
            end

            -- Ripgrep emits matches in column order. Keep the first per file/line.
            local row = item.pos[1]
            if group.rows[row] then
                return
            end
            group.rows[row] = true
            item.parent = group.parent
            item.search_row = row
            item.last = true
            if group.previous then
                group.previous.last = false
            end
            group.previous = item
            cb(item)
        end)
    end
end

function M.format(item, picker)
    local snacks = require("snacks")
    if not item.parent then
        return snacks.picker.format.filename(item, picker)
    end

    local ret = snacks.picker.format.tree(item, picker)
    if item.positions then
        snacks.picker.highlight.matches(ret, item.positions, snacks.picker.highlight.offset(ret))
    end
    snacks.picker.highlight.format(item, item.line or "", ret)
    ret[#ret + 1] = { "  …  ", "SnacksPickerDelim" }
    ret[#ret + 1] = { tostring(item.pos[1]), "SnacksPickerRow" }
    ret[#ret + 1] = { ":", "SnacksPickerDelim" }
    -- Snacks stores byte columns zero-based; display the usual one-based column.
    ret[#ret + 1] = { tostring(item.pos[2] + 1), "SnacksPickerCol" }
    return ret
end

function M.move_file(picker, direction)
    local list = picker.list
    local step = list.reverse and -direction or direction
    local index = list.cursor + step
    while index >= 1 and index <= list:count() do
        local item = list:get(index)
        if item and not item.parent then
            list:view(index)
            return
        end
        index = index + step
    end
end

-- Snacks throttles live input for 200 ms. Flush only pending edits after
-- a short pause. Snacks skips an unchanged search on its trailing update.
local function live_input(picker)
    local input = picker.input
    local flush = Snacks.util.debounce(function()
        if picker.closed or not picker.opts.live or not input.win:valid() then return end
        local text = input:get()
        if text == input.filter.search then return end
        input.filter.search = text
        picker:find({ refresh = false })
    end, { ms = 35 })
    vim.api.nvim_create_autocmd({ "TextChangedI", "TextChanged" }, {
        buffer = input.win.buf,
        callback = flush,
    })
end

function M.opts()
    local keys = {
        ["<C-j>"] = { "next_file", mode = { "i", "n" }, desc = "Next file" },
        ["<C-Down>"] = { "next_file", mode = { "i", "n" }, desc = "Next file" },
        ["<C-k>"] = { "prev_file", mode = { "i", "n" }, desc = "Previous file" },
        ["<C-Up>"] = { "prev_file", mode = { "i", "n" }, desc = "Previous file" },
    }
    return {
        finder = M.finder,
        on_show = live_input,
        format = M.format,
        matcher = { keep_parents = true, sort_empty = true },
        sort = { fields = { "file", "search_row", "idx" } },
        formatters = { file = { min_width = 0 } },
        actions = {
            next_file = function(picker) M.move_file(picker, 1) end,
            prev_file = function(picker) M.move_file(picker, -1) end,
        },
        win = {
            input = { keys = vim.deepcopy(keys) },
            list = { keys = vim.deepcopy(keys) },
        },
    }
end

return M
