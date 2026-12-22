-- fzf-lua is the primary fuzzy picker. It replaces snacks.picker for all
-- file finding, grep, LSP goto/references/symbols, buffers, recent files,
-- git log, commands/keymaps, and colorscheme switching, and it takes over
-- `vim.ui.select` (code actions, rename prompts, the refactor menu).
--
-- snacks.nvim stays for the devdocs pickers, the opencode.nvim "mention
-- selected file" action, and the non-picker modules (terminal, gitbrowse,
-- rename, statuscolumn, scope, dim, bigfile, toggles). See plugins/snacks.lua.

-- Shared exclude list, mirroring the old snacks fd/rg setup. `.git`/`.jj` are
-- already excluded by fzf-lua's default fd_opts/rg_opts, so they are omitted
-- here and the rest are appended below.
local excludes = {
  "node_modules",
  ".venv",
  "__pycache__",
  ".mypy_cache",
  ".ruff_cache",
  ".pytest_cache",
  ".svelte-kit",
  ".gradle",
  "target",
  "build",
  "dist",
  ".cache",
}

local function fd_excludes()
  local parts = {}
  for _, d in ipairs(excludes) do
    parts[#parts + 1] = "--exclude " .. d
  end
  return table.concat(parts, " ")
end

local function rg_excludes()
  local parts = {}
  for _, d in ipairs(excludes) do
    -- quote `!` so the shell doesn't treat it as history expansion
    parts[#parts + 1] = '-g "!' .. d .. '"'
  end
  return table.concat(parts, " ")
end

local function grep_word_or_visual()
  local m = vim.fn.mode(1)
  if m == "v" or m == "V" or m == "\22" then
    require("fzf-lua").grep_visual()
  else
    require("fzf-lua").grep_cword()
  end
end

return {
  "ibhagwan/fzf-lua",
  event = "VeryLazy",
  ---@type fzf-lua.Config
  opts = {
    winopts = {
      preview = {
        -- Native bat preview avoids synchronous Neovim/Lua preview work while
        -- changing selections in file-heavy pickers (ff/fr/oldfiles).
        default = "bat",
        -- Keep the fallback builtin preview responsive, too.
        delay = 100,
      },
    },
    previewers = {
      builtin = {
        -- Skip syntax highlighting for very large files (default 0 = no cap,
        -- which makes previewing big files stutter).
        syntax_limit_l = 5000,
      },
    },
    files = {
      hidden = true, -- match old snacks/fzf-lua fd/rg invocation
      follow = true,
      fd_opts = "--color=never --type f --type l --exclude .git --exclude .jj " .. fd_excludes(),
      rg_opts = "--color=never --files -g \"!.git\" -g \"!.jj\" " .. rg_excludes(),
    },
    grep = {
      hidden = true,
      follow = true,
      -- NOTE: `-e` must come LAST — rg treats the token after `-e` as the
      -- pattern, so globs placed after it get mis-parsed as filenames.
      rg_opts = "--column --line-number --no-heading --color=always --smart-case --max-columns=4096 "
        .. rg_excludes()
        .. " -e",
    },
  },
  config = function(_, opts)
    local fzf = require("fzf-lua")
    fzf.setup(opts)
    fzf.register_ui_select()
  end,
  keys = {
    -- Files / buffers
    { "<leader><space>", function() require("fzf-lua").files() end, desc = "Smart Find Files" },
    { "<leader>ff", function() require("fzf-lua").files() end, desc = "Find Files" },
    { "<leader>fr", function() require("fzf-lua").oldfiles() end, desc = "Recent Files" },
    { "<leader>,", function() require("fzf-lua").buffers() end, desc = "Buffers" },
    { "<leader>f.", function() require("fzf-lua").resume() end, desc = "Resume Last Picker" },
    -- Search
    { "<leader>fc", function() require("fzf-lua").live_grep() end, desc = "Find Content (Grep)" },
    { "<leader>fw", grep_word_or_visual, mode = { "n", "x" }, desc = "Grep Word / Selection" },
    { "<leader>f/", function() require("fzf-lua").blines() end, desc = "Search Current Buffer" },
    { "<leader>fB", function() require("fzf-lua").lines() end, desc = "Search Open Buffers" },
    -- LSP
    { "gd", function() require("fzf-lua").lsp_definitions() end, desc = "Goto Definition" },
    { "gD", function() require("fzf-lua").lsp_declarations() end, desc = "Goto Declaration" },
    { "gr", function() require("fzf-lua").lsp_references() end, nowait = true, desc = "References" },
    { "gI", function() require("fzf-lua").lsp_implementations() end, desc = "Goto Implementation" },
    { "gy", function() require("fzf-lua").lsp_typedefs() end, desc = "Goto Type Definition" },
    { "<leader>fs", function() require("fzf-lua").lsp_document_symbols() end, desc = "Document Symbols" },
    { "<leader>fS", function() require("fzf-lua").lsp_live_workspace_symbols() end, desc = "Workspace Symbols" },
    { "<leader>fd", function() require("fzf-lua").diagnostics_document() end, desc = "Document Diagnostics" },
    -- Git / Misc
    { "<leader>fg", function() require("fzf-lua").git_commits() end, desc = "Git Log" },
    { "<leader>fa", function() require("fzf-lua").commands() end, desc = "Commands" },
    { "<leader>fk", function() require("fzf-lua").keymaps() end, desc = "Keymaps" },
    { "<leader>uC", function() require("fzf-lua").colorschemes() end, desc = "Colorschemes" },
  },
}
