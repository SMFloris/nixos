# Neovim

Personal Neovim configuration managed by Home Manager through the custom
`programs.neonix` wrapper. The generated config is linked to `~/.config/nvim`;
edit the files in this directory, then run `./rebuild.sh switch` from the
repository root.

## Layout

- `init.lua` — entry point and lazy.nvim bootstrap.
- `lua/flow/` — editor options, keymaps, formatting, and shared behavior.
- `lua/plugins/` — one lazy.nvim specification per feature or plugin.
- `.packages` — Nix references for editor tools. Custom derivations live in `programs.neonix.extraPackages` in `common/flow.nix`.
- `lazy-lock.json` — pinned plugin revisions.

The setup uses `mini.nvim` and `snacks.nvim` for many of its editor utilities;
their configuration lives in `lua/plugins/mini.lua` and
`lua/plugins/snacks.lua`.

The leader key is `Space`. Press it and wait for WhichKey to discover the
available mappings. Use `:Lazy` to inspect plugins and `:checkhealth` when
troubleshooting Neovim, providers, or language servers.

Use `:checkhealth neonix` to check the environment and `:NeonixWhy pyright`
to find a package declaration. Run `nvim --headless -l ~/.config/nvim/lsp_check.lua`
to check the configured tools. The language servers use Neovim's PATH.

The NixOS snapshot in `common/` includes the Neonix repository's `neonix.nix`,
`neonix.lua`, `neonix-progress.lua`, `neonix-tools.js` and `home-manager.nix`.
The last file is named `neonix-hm-module.nix` here. Update them together.

## External tools

`.packages` lists language servers, formatters, Go debugging, Git, Tree-sitter
build tools and clipboard utilities. `programs.neonix.extraPackages` in
`common/flow.nix` supplies the custom tools, Python with Pydantic and pytest, and a
basic TeX Live environment with latexmk and latexindent. Snacks loads SQLite
directly from its Nix store path in `lua/plugins/snacks.lua`.

Conduit uses `acpx`, `codex-acp` and `codex` from Neonix's npm directory.
The `lcodex` terminal and ACP sessions use `~/.codex-lemon`. Use `:NeonixUpdate` to update
the three npm tools. Nix packages follow the system's pinned Nixpkgs.

## Editing and tests

- `Space Space` resumes the last picker or opens Smart Find.
- `Space ld`, `Space lp`, and `Space lD` show buffer, project, and workspace diagnostics.
- `Space lf` formats the buffer or selection with Conform. Use `:ConformInfo` to see
  the chosen tool. Set `vim.b.format_on_save = true` for one buffer or
  `vim.g.format_on_save = true` for the session. Both default to off.
- Use `if`/`af`, `ic`/`ac`, and `iP`/`aP` for functions, classes and parameters
  in visual or operator-pending mode. `[g` and `]g` jump between functions.
- `Space Tn` runs the nearest test, `Tf` the file, `Tl` the last test,
  `Ts` the summary and `To` the output. Prefix each with Space.
  Adapters support Python, Go and project-local Jest.
- ShellCheck and Hadolint run when reading and saving shell scripts and Dockerfiles.

## Projects

Pyright and Python tests prefer a project `.venv`, then `VIRTUAL_ENV`, then
Neonix's Python with pytest. Install project dependencies in the selected
environment. Prettier and TypeScript prefer workspace installations.

For an approved `.envrc` using `use flake` or `use nix`, launch with
`direnv exec . nvim` to inherit the development shell. Switching directories
with `:cd` switches the ShaDa file. Existing in-memory history can carry over.

Helm templates and values files use Helm LS inside a chart. Mark Kubernetes
manifests with `.k8s.yaml` or `.k8s.yml`, or keep them under `k8s/`.
Other YAML and JSON files use SchemaStore associations.

## Search

Open Files with `Space ff` or live grep with `Space fw`. Type a query on its
own or put a path filter before ` -- `. Smart Find accepts the same filters.

| Input | Scope |
| --- | --- |
| `*.ts -- login` | TypeScript files at any depth |
| `api -- login` | Any folder named `api`, including `tests/api` |
| `./api/ -- login` | Only the top-level `api` tree |
| `src/api/**/*.{ts,tsx} -- login` | TS and TSX files directly or deeper under `src/api` |

- `Alt-d` adds a folder, `Alt-e` adds an extension, and `Alt-x` clears the filter.
  You can start with the query and add both filters in either order.
- Use `Tab` and `Shift-Tab` to cycle completions, then `Enter` to accept.
  Start with `./` or `*` to complete a filter directly. Elsewhere Tab selects results.
- `Alt-k` shows key bindings. `Ctrl-v` opens a vertical split. `Alt-z` inspects an item.
- In grep, `Ctrl-j/k` jumps between files, `Alt-r` toggles regex, and `Ctrl-g`
  switches between live search and fuzzy filtering of the matches.
