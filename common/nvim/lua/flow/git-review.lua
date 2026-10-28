local M = {}

function M.open()
    require("snacks").lazygit({
        -- Give review its own terminal, so toggling it preserves the current diff.
        args = { "--screen-mode", "normal" },
        win = {
            on_buf = function(terminal)
                local attempts = 0
                local function focus_diff()
                    if not terminal:buf_valid() then
                        return
                    end
                    local channel = vim.bo[terminal.buf].channel
                    if channel == 0 or vim.fn.jobwait({ channel }, 0)[1] ~= -1 then
                        return
                    end
                    local screen = table.concat(vim.api.nvim_buf_get_lines(terminal.buf, 0, -1, false), "\n")
                    -- Wait for the Files panel and its footer, rather than sending
                    -- keys during startup or into a welcome/error dialog.
                    if screen:find("[2]", 1, true) and screen:find("Stage:", 1, true) then
                        vim.api.nvim_chan_send(channel, "20")
                        return
                    end
                    attempts = attempts + 1
                    if attempts < 100 then
                        vim.defer_fn(focus_diff, 50)
                    else
                        vim.notify("Lazygit: press 2 then 0 to focus the diff after closing any startup dialog.", vim.log.levels.INFO)
                    end
                end
                vim.defer_fn(focus_diff, 50)
            end,
        },
    })
end

return M
