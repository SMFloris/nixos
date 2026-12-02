local M = {}

-- A plain query searches everywhere; "path pattern -- query" restricts files.
function M.parse(search)
    local glob, query = search:match("^(.-)%s+%-%-%s*(.*)$")
    if not glob then
        return search
    end
    glob = vim.trim(glob)
    return vim.trim(query), glob ~= "" and glob or nil
end

function M.path_matcher(pattern)
    if not pattern then
        return function() return true end
    end
    -- `.*` and regex operators opt into regex paths; ordinary `*` stays a glob.
    local regex = pattern:find(".*", 1, true) or pattern:find("[%^%$%(%)|%+\\]")
    local expression = regex and ("\\v" .. pattern) or vim.fn.glob2regpat(pattern)
    local ok, compiled = pcall(vim.regex, expression)
    return function(file)
        -- Incomplete patterns while typing simply produce no results.
        return ok and compiled:match_str(file) ~= nil
    end
end

-- Keep Snacks' ripgrep parsing, live search and match highlights.
function M.finder(opts, ctx)
    local query, glob = M.parse(ctx.filter.search)
    if query == "" then
        return function() end
    end
    local matches_path = M.path_matcher(glob)
    local grep_opts = vim.tbl_extend("force", {}, opts)
    if glob and not (glob:find(".*", 1, true) or glob:find("[%^%$%(%)|%+\\]")) then
        grep_opts.args = vim.list_extend(vim.deepcopy(opts.args or {}), { "--glob", glob })
    end
    local grep_ctx = ctx:clone()
    grep_ctx.filter = ctx.filter:clone()
    grep_ctx.filter.search = query
    local find = require("snacks.picker.source.grep").grep(grep_opts, grep_ctx)
    return function(cb)
        local files = {}
        find(function(item)
            if not matches_path(item.file) then
                return
            end
            local group = files[item.file]
            if not group then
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

function M.opts()
    local keys = {
        ["<C-j>"] = { "next_file", mode = { "i", "n" }, desc = "Next file" },
        ["<C-Down>"] = { "next_file", mode = { "i", "n" }, desc = "Next file" },
        ["<C-k>"] = { "prev_file", mode = { "i", "n" }, desc = "Previous file" },
        ["<C-Up>"] = { "prev_file", mode = { "i", "n" }, desc = "Previous file" },
    }
    return {
        finder = M.finder,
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
