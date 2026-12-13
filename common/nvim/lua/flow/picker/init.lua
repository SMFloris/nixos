local function picker_hint(opts)
    local hint = {
        { " ", "SnacksFooter" },
        { " <C-v> ", "SnacksFooterKey" },
        { "vertical", "SnacksFooterDesc" },
    }

    local function add(key, description)
        hint[#hint + 1] = { "  " .. key .. " ", "SnacksFooterKey" }
        hint[#hint + 1] = { description, "SnacksFooterDesc" }
    end

    local source = opts.source
    if source ~= "git_status" and source ~= "git_diff" then
        add("<Tab>", "select")
    end

    if source == "explorer" then
        add("<leader>ma", "mark")
    elseif source == "recent" then
        add(".lua$", "type")
        add("^src/", "prefix")
        add("<A-r>", "regex")
    elseif source == "buffers" then
        add("dd", "delete")
    elseif source == "diagnostics" or source == "diagnostics_buffer" then
        add("<C-q>", "quickfix")
    elseif source == "git_status" or source == "git_diff" then
        add("<Tab>", "stage")
        add("<C-r>", "restore")
    elseif source == "keymaps" then
        add("<A-g>", "global")
        add("<A-b>", "buffer")
    elseif source == "marks" then
        add("<C-x>", "delete")
    elseif opts.title == "Global Marks" then
        add("A-Z", "jump")
        add("dd", "delete")
    end

    add("?", "help")
    hint[#hint + 1] = { " ", "SnacksFooter" }
    return hint
end

local function show_picker_hints(opts)
    -- The picker health probe has no list window.
    if not (opts.win and opts.win.list) then return opts end
    if require("flow.picker.search").setup(opts) then return opts end
    opts.win.list.footer = picker_hint(opts)
    opts.win.list.footer_pos = "center"

    local function add_footer_border(node)
        if type(node) ~= "table" then
            return
        end
        if node.win == "list" and (node.border == nil or node.border == "none") then
            node.border = "bottom"
        end
        for _, child in ipairs(node) do
            add_footer_border(child)
        end
    end

    for _, preset in pairs(opts.layouts or {}) do
        add_footer_border(preset.layout)
    end
    add_footer_border(opts.layout and opts.layout.layout)

    return opts
end

local function is_recall_marked(path)
    return require("flow.marks").is_marked(path)
end

local function toggle_explorer_mark(picker, item)
    if not item or item.dir then
        vim.notify("Recall marks can only be set on files", vim.log.levels.INFO)
        return
    end

    if require("flow.marks").toggle(item.file) then
        picker:find({ refresh = true })
    end
end

local function reveal_marked_files(picker)
    local actions = require("snacks.explorer.actions")
    local tree = require("snacks.explorer.tree")
    local cwd = vim.fs.normalize(picker:cwd())
    local include = vim.deepcopy(picker.opts.include or {})
    local included = {}

    for _, path in ipairs(include) do
        included[path] = true
    end

    local revealed = false
    for _, mark in ipairs(require("recall.utils").sorted_global_marks()) do
        local file = vim.fs.normalize(mark.info.file)
        if tree:in_cwd(cwd, file) and vim.uv.fs_stat(file) then
            tree:open(file)
            revealed = true

            local path = file
            while path and path ~= cwd do
                if not included[path] then
                    include[#include + 1] = path
                    included[path] = true
                end
                path = vim.fs.dirname(path)
            end
        end
    end

    if revealed then
        picker.opts.include = include
        actions.update(picker, { target = false, refresh = true })
    end
end

local function resume_or_find()
    local picker = require("snacks").picker
    if next(require("snacks.picker.resume").state) then
        return picker.resume()
    end
    return picker.smart()
end

return {
    hints = show_picker_hints,
    marked = is_recall_marked,
    toggle = toggle_explorer_mark,
    reveal = reveal_marked_files,
    resume_or_find = resume_or_find,
}
