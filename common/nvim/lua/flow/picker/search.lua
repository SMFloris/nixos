local M = {}
local sources = { files = true, smart = true, grep = true, grep_word = true, grep_buffers = true }

-- Match complete path components anywhere unless explicitly anchored with ./.
local function compile(scope)
    if scope:find("[%^%$%(%)|\\]") or scope:match("^%.%*") or scope:find("/.*", 1, true) then
        local ok, regex = pcall(vim.regex, "\\v" .. scope)
        return function(path) return ok and regex:match_str(path) ~= nil end
    end
    local anchored = vim.startswith(scope, "./")
    local glob = scope:gsub("^%./", "")
    if vim.endswith(glob, "/") then
        glob = glob .. "**"
    elseif not glob:find("[*?%[{}]") and not vim.fs.basename(glob):find(".", 1, true) then
        glob = glob .. "/**"
    end
    if not anchored and not vim.startswith(glob, "**/") then glob = "**/" .. glob end
    -- Avoid running the full glob grammar for simple suffixes and folders.
    local ext = glob:match("^%*%*/%*(%.[%w_+.-]+)$")
    if ext then return function(path) return path:sub(-#ext) == ext end, glob end
    local folder = glob:match("^%*%*/([^*?%[{}]+)/%*%*$")
    if folder then
        local first, nested = folder .. "/", "/" .. folder .. "/"
        return function(path)
            return path:sub(1, #first) == first or path:find(nested, 1, true) ~= nil
        end, glob
    end
    local ok, pattern = pcall(vim.glob.to_lpeg, glob)
    return function(path) return ok and pattern and pattern:match(path) ~= nil end, glob
end

function M.parse(text)
    local prefix, query = text:match("^(.-)%s+%-%-%s+(.*)$")
    if not prefix then prefix = text:match("^(.-)%s+%-%-$") end
    if not prefix then return text end
    return query or "", vim.trim(prefix)
end

-- Snacks passes a clone. History and resume keep the original input intact.
local function transform_filter(picker, filter)
    local pattern, scope = M.parse(filter.pattern)
    filter.pattern = pattern
    if picker.opts.source ~= "grep_word" or picker.opts.live then
        local search, prefix = M.parse(filter.search)
        filter.search = search
        scope = scope or prefix
    end
    filter.scope = scope
    local previous = picker.finder.filter
    if previous and previous.scope == scope then
        filter.matches_path, filter.glob = previous.matches_path, previous.glob
        return false
    end
    if scope and scope ~= "" then filter.matches_path, filter.glob = compile(scope) end
    filter.rescope = previous ~= nil
    return filter.rescope
end

function M.matches(file, filter)
    if not filter.matches_path then return true end
    if not file then return false end
    if file:sub(1, 1) == "/" then
        local root = filter.cwd:gsub("/$", "") .. "/"
        if vim.startswith(file, root) then file = file:sub(#root + 1) end
    end
    return filter.matches_path(file)
end

-- Keep a snapshot only for this picker. A refresh or visibility toggle
-- always starts a new scan. Changing just the glob reuses the paths.
function M.files(opts, ctx)
    local picker, filter = ctx.picker, ctx.filter
    local find = require("snacks.picker.source.files").files
    if (picker.opts.source ~= "files" and picker.opts.source ~= "smart")
        or filter.search ~= "" or opts.dirs or opts.rtp or opts.ft then
        picker.flow_files = nil
        return find(opts, ctx)
    end
    local cache = picker.flow_files
    if filter.rescope and cache and cache.cwd == filter.cwd then
        return function(cb)
            local yield = require("snacks.picker.util.async").yielder(2)
            for _, path in ipairs(cache.paths) do
                yield()
                if not filter.matches_path or filter.matches_path(path) then
                    cb({ file = path, text = path, cwd = filter.cwd, flow_matched = true })
                end
            end
        end
    end

    picker.flow_files, picker.flow_candidates = nil, nil
    local scan = find(opts, ctx)
    return function(cb)
        local paths = {}
        scan(function(item)
            paths[#paths + 1] = item.file
            cb(item)
        end)
        picker.flow_files = { cwd = filter.cwd, paths = paths }
    end
end

local function index(paths)
    local dirs, exts = {}, {}
    for file in paths do
        local ext = file:match("%.([%w_+-]+)$")
        if ext then exts[ext] = true end
        local dir = file:match("^(.*/)")
        while dir and not dirs[dir] do
            dirs[dir] = true
            dir = dir:match("^(.*/)[^/]+/$")
        end
    end
    local values = { ext = vim.tbl_keys(exts), dir = vim.tbl_keys(dirs) }
    for _, list in pairs(values) do table.sort(list) end
    return values
end

-- Files and Smart Find already have paths. Grep needs a separate scan on
-- first completion because its results only include files containing a match.
local function candidates(picker, callback)
    local opts, cwd = picker.opts, picker:cwd()
    local args = { "fd", "-j8", "-0", "-t", "f", "-t", "l", "--strip-cwd-prefix", "-E", ".git" }
    if opts.hidden then table.insert(args, "--hidden") end
    if opts.ignored then table.insert(args, "--no-ignore") end
    if opts.follow then table.insert(args, "--follow") end
    local key = cwd .. "\0" .. table.concat(args, " ")
    local cache = picker.flow_candidates
    if cache and cache.key == key then
        if cache.values then callback(cache.values) else cache.callback = callback end
        return
    end
    cache = { key = key, callback = callback }
    picker.flow_candidates = cache
    local files = picker.flow_files
    if files and files.cwd == cwd then
        local i = 0
        cache.values = index(function()
            i = i + 1
            return files.paths[i]
        end)
        cache.callback = nil
        return callback(cache.values)
    end
    vim.system(args, { cwd = cwd }, vim.schedule_wrap(function(result)
        if picker.closed or picker.flow_candidates ~= cache then return end
        if result.code ~= 0 then
            picker.flow_candidates = nil
            return Snacks.notify.warn("Could not read project files for completion")
        end
        cache.values = index(result.stdout:gmatch("[^%z]+"))
        cache.callback(cache.values)
        cache.callback = nil
    end))
end

local function feed(keys)
    vim.api.nvim_feedkeys(vim.keycode(keys), "in", false)
end

local function complete(picker, reverse, shortcut)
    if vim.fn.pumvisible() == 1 then
        return feed(reverse and "<C-p>" or "<C-n>")
    end
    local line, col = picker.input:get(), vim.fn.col(".") - 1
    local sep = line:find(" -- ", 1, true)
    local prefix = line:sub(1, col)
    local active = sep and col < sep or not sep and (prefix:match("^%./") or prefix:match("^%*"))
    if not active or vim.fn.mode() ~= "i" then
        return picker:action(reverse and "select_and_prev" or "select_and_next")
    end
    local ext = prefix:match("%*%.([%w_+-]*)$") or prefix:match("%*%.{[^}]*[,{]([%w_+-]*)$")
        or prefix:match("%*%.{([%w_+-]*)$")
    if prefix == "*" then ext = "" end
    local base = prefix:match("^%./") or prefix:match("^%*%*/") or ""
    local needle = ext or prefix:sub(#base + 1)
    local start = col - #needle + 1
    candidates(picker, function(values)
        if picker.closed or vim.api.nvim_get_current_buf() ~= picker.input.win.buf
            or vim.fn.mode() ~= "i" or picker.input:get() ~= line or vim.fn.col(".") ~= col + 1 then return end
        local options = ext and values.ext or values.dir
        if needle ~= "" then options = vim.fn.matchfuzzy(options, needle, { limit = 100 }) end
        local words = {}
        for i = 1, math.min(100, #options) do
            local word = options[i]
            if prefix == "*" then word = "." .. word end
            words[i] = { word = word, menu = ext and "ext" or "dir" }
        end
        if #words == 0 then return Snacks.notify.info(ext and "No matching extensions" or "No matching folders") end
        vim.bo.completeopt = shortcut and "menu,menuone,noselect" or "menu,menuone"
        vim.fn.complete(start, words)
    end)
end

local function set_input(picker, text)
    if picker.opts.live then picker.input:set(nil, text) else picker.input:set(text) end
end

local function insert_filter(picker, extension)
    local query, scope = M.parse(picker.input:get())
    local prefix, suffix = "", ""
    if extension then
        local dir = (scope or ""):match("^([^*?{]*)") or ""
        if dir ~= "" and not vim.endswith(dir, "/") then dir = dir .. "/" end
        prefix = dir == "" and "*." or dir .. "**/*."
    else
        local ext = (scope or ""):match("(%*%.[^/]+)$")
        if ext then suffix = "**/" .. ext end
    end
    set_input(picker, prefix .. suffix .. " -- " .. query)
    vim.api.nvim_win_set_cursor(picker.input.win.win, { 1, #prefix })
    complete(picker, false, true)
end

local function accept(picker)
    if vim.fn.pumvisible() == 0 then return picker:action("confirm") end
    local line = picker.input:get()
    local add_separator = not line:find(" -- ", 1, true) and not line:match("{[^}]*$")
    feed("<C-y><End>" .. (add_separator and " -- " or ""))
end

local function footer(parts)
    local chunks = {}
    for _, pair in ipairs(parts) do
        table.insert(chunks, { " " .. pair[1] .. " ", "SnacksFooterKey" })
        table.insert(chunks, { pair[2] .. " ", "SnacksFooterDesc" })
    end
    return chunks
end

function M.setup(opts)
    if not sources[opts.source] or not opts.win.input then return false end
    opts.filter = opts.filter or {}
    opts.filter.transform = transform_filter
    if not opts.source:find("grep") then
        local original = Snacks.picker.config.transform(opts)
        opts.transform = function(item, ctx)
            if not item.flow_matched and not M.matches(item.file, ctx.filter) then return false end
            if original then return original(item, ctx) end
        end
    end

    opts.actions = opts.actions or {}
    local keys = opts.win.input.keys
    local function bind(lhs, name, desc, action, modes)
        if action then opts.actions[name] = action end
        keys[Snacks.util.normkey(lhs)] = { name, mode = modes or { "i", "n" }, desc = desc }
    end
    bind("<Tab>", "filter_next", "Complete/select", function(p) complete(p, false) end)
    bind("<S-Tab>", "filter_prev", "Previous", function(p) complete(p, true) end)
    bind("<CR>", "filter_accept", "Accept/open", accept)
    bind("<A-e>", "filter_ext", "Add extension", function(p) insert_filter(p, true) end, { "i" })
    bind("<A-d>", "filter_dir", "Add folder", function(p) insert_filter(p, false) end, { "i" })
    bind("<A-x>", "filter_clear", "Clear filter", function(p)
        set_input(p, (M.parse(p.input:get())))
    end)
    bind("<A-z>", "inspect", "Inspect item")
    bind("<A-k>", "toggle_help_input", "All shortcuts")
    local grep = opts.source:find("grep")
    if grep or opts.source == "smart" then
        opts.layout.preset = vim.o.columns >= 120 and "telescope" or "telescope_no_preview"
    end
    opts.win.input.footer = footer({ { "Alt-d", "folder" }, { "Alt-e", "ext" }, { "Alt-x", "clear" }, { "Alt-k", "keys" } })
    opts.win.list.footer = footer({ { "*.lua --", "query" }, { "Tab", "complete/select" }, { "↵", "open" } })
    opts.win.preview.footer = footer(grep
        and { { "Ctrl-j/k", "files" }, { "Alt-r", "regex" }, { "Ctrl-g", "fuzzy" } }
        or { { "Alt-h", "hidden" }, { "Alt-i", "ignored" }, { "Ctrl-v", "split" } })
    return true
end

return M
