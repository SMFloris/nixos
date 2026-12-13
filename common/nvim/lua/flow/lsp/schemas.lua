local M = {}

local function chart_file(path)
    local chart = vim.fs.root(path, "Chart.yaml")
    if not chart then return end
    local relative = vim.fs.relpath(chart, path)
    if relative:match("^templates/") then return "helm" end
    if relative:match("^values[^/]*%.ya?ml$") then return "yaml.helm-values" end
end

function M.setup()
    vim.filetype.add({
        pattern = {
            [".*%.blade%.php"] = "blade",
            [".*%.ya?ml"] = chart_file,
            [".*/templates/.*%.tpl"] = chart_file,
        },
    })
    vim.treesitter.language.register("yaml", "yaml.helm-values")
    vim.lsp.config("helm_ls", { workspace_required = true })
    vim.lsp.config("yamlls", {
        filetypes = { "yaml", "yaml.docker-compose", "yaml.gitlab" },
        before_init = function(_, config)
            local yaml = config.settings.yaml
            yaml.schemaStore = { enable = false, url = "" }
            yaml.schemas = require("schemastore").yaml.schemas()
            yaml.schemas.kubernetes = { "*.k8s.yaml", "*.k8s.yml", "**/k8s/**/*.yaml", "**/k8s/**/*.yml" }
        end,
    })
    vim.lsp.config("jsonls", {
        settings = { json = {} },
        before_init = function(_, config)
            config.settings.json = { schemas = require("schemastore").json.schemas(), validate = { enable = true } }
        end,
    })
end

return M
