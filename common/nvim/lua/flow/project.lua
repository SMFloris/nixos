local M = {}

function M.root()
    local cwd = vim.uv.cwd()
    return vim.fs.root(cwd, { ".git", "pyproject.toml", "package.json", "Cargo.toml", "go.mod" }) or cwd
end

function M.python(root)
    for _, env in ipairs({ vim.fs.joinpath(root or M.root(), ".venv"), vim.env.VIRTUAL_ENV }) do
        local python = vim.fs.joinpath(env, "bin/python")
        if vim.fn.executable(python) == 1 then return python end
    end
    return vim.fn.exepath("python")
end

function M.setup()
    if vim.o.shadafile == "NONE" or vim.list_contains(vim.v.argv, "-i") then return end
    local dir = vim.fn.stdpath("state") .. "/project-shada"
    vim.fn.mkdir(dir, "p")
    local function path()
        return dir .. "/" .. vim.fn.sha256(M.root()):sub(1, 16) .. ".shada"
    end
    vim.o.shadafile = path()
    vim.api.nvim_create_autocmd("DirChanged", {
        pattern = "global",
        callback = function()
            local target = path()
            if target == vim.o.shadafile then return end
            vim.cmd.wshada()
            vim.o.shadafile = target
            if vim.fn.filereadable(target) == 1 then vim.cmd("rshada!") end
        end,
    })
end

return M
