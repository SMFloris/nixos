local M = {}

function M.finder(opts, ctx)
    local file = vim.api.nvim_buf_get_name(ctx.filter.current_buf)
    local cwd = vim.fs.dirname(file)
    local line = vim.api.nvim_win_get_cursor(ctx.filter.current_win)[1]
    local history = require("snacks.picker.source.git").log(opts, ctx)
    local changes = require("snacks.picker.source.proc").proc({
        cmd = "git",
        cwd = cwd,
        args = { "--no-pager", "diff", "--no-ext-diff", "--name-only", "HEAD", "--", file },
    }, ctx)

    return function(cb)
        local changed = false
        changes(function(item)
            changed = changed or item.text ~= ""
        end)
        if changed then
            cb({
                text = "Local changes",
                local_changes = true,
                status = " M",
                file = file,
                cwd = cwd,
                source_line = line,
            })
        end
        history(function(item)
            item.source_line = line
            cb(item)
        end)
    end
end

function M.format(item, picker)
    if item.local_changes then
        return { { item.text, "SnacksPickerGitStatusModified" } }
    end
    return require("snacks.picker.format").git_log(item, picker)
end

-- Translate a file line to a row in a unified diff, using the nearest visible
-- line when the source line is outside the diff's context.
function M.diff_position(lines, target)
    local file_line, nearest, distance = nil, 1, math.huge
    for row, text in ipairs(lines) do
        local start = text:match("^@@ %-%d+,?%d* %+(%d+),?%d* @@")
        if start then
            file_line = tonumber(start)
        elseif text:match("^diff %-%-") then
            file_line = nil
        elseif file_line and (text:sub(1, 1) == " " or text:sub(1, 1) == "+") then
            local delta = math.abs(file_line - target)
            if delta < distance then
                nearest, distance = row, delta
            end
            file_line = file_line + 1
        end
    end
    return nearest
end

function M.preview(ctx)
    local cmd = { "git", "--no-pager" }
    vim.list_extend(cmd, ctx.picker.opts.previewers.git.args or {})
    if ctx.item.local_changes then
        vim.list_extend(cmd, { "diff", "--no-ext-diff", "--no-color", "HEAD", "--", ctx.item.file })
    else
        vim.list_extend(cmd, { "show", "--no-ext-diff", "--no-color", ctx.item.commit, "--" })
        vim.list_extend(cmd, ctx.item.files or { ctx.item.file })
    end
    local item = ctx.item
    return require("snacks.picker.preview").cmd(cmd, ctx, {
        ft = (item.local_changes) and "diff" or "git",
        on_exit = function(_, code)
            if code ~= 0 or ctx.preview.item ~= item or not item.source_line
                or not vim.api.nvim_win_is_valid(ctx.win)
                or not vim.api.nvim_buf_is_valid(ctx.buf) then
                return
            end
            local lines = vim.api.nvim_buf_get_lines(ctx.buf, 0, -1, false)
            vim.api.nvim_win_set_cursor(ctx.win, { M.diff_position(lines, item.source_line), 0 })
            vim.api.nvim_win_call(ctx.win, function() vim.cmd("normal! zz") end)
            vim.wo[ctx.win].cursorline = true
        end,
    })
end

return M
