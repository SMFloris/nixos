return function()
    local line = vim.api.nvim_win_get_cursor(0)[1]
    require("snacks").picker.diagnostics_buffer({
        on_show = function(picker)
            require("flow.diagnostic-format").prepare(picker)
            local function select_nearest()
                if picker.closed then
                    return
                end
                local nearest, distance = nil, math.huge
                for item, index in picker:iter() do
                    local delta = math.abs(item.pos[1] - line)
                    if delta < distance then
                        nearest, distance = index, delta
                    end
                end
                if nearest then
                    picker.list:view(nearest)
                end
            end

            if picker.matcher.task:running() then
                picker.matcher.task:on("done", vim.schedule_wrap(select_nearest))
            else
                select_nearest()
            end
        end,
    })
end
