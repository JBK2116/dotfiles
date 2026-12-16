-- Snacks.nvim is the sole fuzzy-picker backend, replacing fzf-lua. It takes
-- over all file finding, grep, LSP goto/references/symbols, buffers, recent
-- files, and colorscheme switching, and also replaces `vim.ui.select` (code
-- actions, rename prompts, the refactor menu, devdocs pickers). Beyond the
-- picker, it provides the dashboard, scope, bigfile handling, dim, git browse,
-- LSP rename, statuscolumn, and <leader>u toggles.

-- Shared exclude list for fd (files) and rg (grep). Snacks passes these to fd
-- as `-E <dir>` and to rg as `-g '!<dir>'`, mirroring the old fzf-lua setup.
local excludes = {
  ".git",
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

return {
  "folke/snacks.nvim",
  priority = 1000,
  lazy = false,
  ---@type snacks.Config
  opts = {
    input = { enabled = true },
    terminal = { enabled = true },
    bigfile = { enabled = true },
    dashboard = {
      enabled = false,
      sections = {
        { section = "header" },
        { section = "keys", gap = 1, padding = 1 },
      },
    },
    dim = {
      enabled = true,
      scope = {
        min_size = 5,
        max_size = 20,
        siblings = true,
      },
    },
    explorer = { enabled = false },
    gh = { enabled = false },
    gitbrowse = { enabled = true, what = "permalink" },
    picker = {
      actions = { -- opencode
        opencode_send = function(...)
          return require("opencode").snacks_picker_send(...)
        end,
      },
      enabled = true,
      sources = {
        -- Match fzf-lua's fd/rg invocation: hidden files + follow symlinks,
        -- skip noisy dirs, respect .gitignore (ignored = false default).
        files = {
          hidden = true,
          follow = true,
          exclude = excludes,
        },
        grep = {
          hidden = true,
          follow = true,
          exclude = excludes,
        },
      },
      ---@type snacks.picker.matcher.Config
      matcher = {
        fuzzy = true,
        smartcase = true,
        ignorecase = true,
        filename_bonus = true, -- matches in the filename get scored higher
        cwd_bonus = true, -- files inside the current working directory rank higher
        frecency = true, -- files you open often or recently bubble up
        sort_empty = true, -- sort results even when search is empty
        file_pos = true,
      },
      layout = {
        preset = "default",
      },
      win = {
        input = {
          keys = {
            ["<C-c>"] = { "close", mode = { "i", "n" } },
            ["<C-a>"] = { "opencode_send", mode = { "n", "i" } }, -- opencode send selection to target
          },
        },
      },
      formatters = {
        file = {
          filename_first = true,
        },
      },
    },
    quickfile = { enabled = true },
    rename = { enabled = true },
    scratch = { enabled = false },
    scope = { enabled = true },
    scroll = { enabled = false },
    statuscolumn = {
      enabled = true,
      left = { "sign" },
      right = { "fold", "git" },
      folds = {
        open = false,
        git_hl = true,
      },
    },
    styles = {
      notification = {
        -- wo = { wrap = true } -- Wrap notifications
      },
    },
  },
  keys = {
    -- Picker keymaps (replaces fzf-lua)
    { "<leader><space>", function() Snacks.picker.smart() end, desc = "Smart Find Files" },
    { "<leader>ff", function() Snacks.picker.files() end, desc = "Find Files" },
    { "<leader>fr", function() Snacks.picker.recent() end, desc = "Recent Files" },
    { "<leader>,", function() Snacks.picker.buffers() end, desc = "Buffers" },
    { "<leader>f.", function() Snacks.picker.resume() end, desc = "Resume Last Picker" },
    -- Search
    { "<leader>fc", function() Snacks.picker.grep() end, desc = "Find Content (Grep)" },
    { "<leader>fw", function() Snacks.picker.grep_word() end, mode = { "n", "x" }, desc = "Grep Word / Selection" },
    { "<leader>f/", function() Snacks.picker.lines() end, desc = "Search Current Buffer" },
    { "<leader>fB", function() Snacks.picker.grep_buffers() end, desc = "Grep Open Buffers" },
    -- LSP
    { "gd", function() Snacks.picker.lsp_definitions() end, desc = "Goto Definition" },
    { "gD", function() Snacks.picker.lsp_declarations() end, desc = "Goto Declaration" },
    { "gr", function() Snacks.picker.lsp_references() end, nowait = true, desc = "References" },
    { "gI", function() Snacks.picker.lsp_implementations() end, desc = "Goto Implementation" },
    { "gy", function() Snacks.picker.lsp_type_definitions() end, desc = "Goto Type Definition" },
    { "<leader>fs", function() Snacks.picker.lsp_symbols() end, desc = "Document Symbols" },
    { "<leader>fS", function() Snacks.picker.lsp_workspace_symbols() end, desc = "Workspace Symbols" },
    { "<leader>fd", function() Snacks.picker.diagnostics_buffer() end, desc = "Document Diagnostics" },
    -- Git / Misc
    { "<leader>fg", function() Snacks.picker.git_log() end, desc = "Git Log" },
    { "<leader>fa", function() Snacks.picker.commands() end, desc = "Commands" },
    { "<leader>fk", function() Snacks.picker.keymaps() end, desc = "Keymaps" },
    { "<leader>st", function() Snacks.picker.todo_comments() end, desc = "TODOs" },
    { "<leader>uC", function() Snacks.picker.colorschemes() end, desc = "Colorschemes" },
    -- Buffer management (uses bufdelete.nvim, not snacks.bufdelete)
    {
      "<leader>bd",
      function()
        local ok, bd = pcall(require, "bufdelete")
        if ok then
          bd.bufdelete(vim.fn.bufnr("%"), false)
        else
          vim.cmd.bdelete()
        end
      end,
      desc = "Delete Buffer (keeps undo)",
    },
    {
      "<leader>bD",
      function()
        local ok, bd = pcall(require, "bufdelete")
        if ok then
          bd.bufdelete(vim.fn.bufnr("%"), true)
        else
          vim.cmd.bwipeout()
        end
      end,
      desc = "Wipe Buffer (nuke undo too)",
    },
    {
      "<leader>bj",
      function()
        vim.cmd("BufWipeJunk")
      end,
      desc = "Wipe Junk Buffers",
    },
    -- Git Browse
    {
      "<leader>gB",
      function()
        Snacks.gitbrowse()
      end,
      desc = "Git Browse (open in browser)",
    },
    -- Rename
    {
      "<leader>cr",
      function()
        Snacks.rename.rename_file()
      end,
      desc = "Rename File (LSP)",
    },
  },
  init = function()
    vim.api.nvim_create_autocmd("User", {
      pattern = "VeryLazy",
      callback = function()
        -- Setup some globals for debugging (lazy-loaded)
        _G.dd = function(...)
          Snacks.debug.inspect(...)
        end
        _G.bt = function()
          Snacks.debug.backtrace()
        end

        -- Override print to use snacks for `:=` command
        if vim.fn.has("nvim-0.11") == 1 then
          vim._print = function(_, ...)
            dd(...)
          end
        else
          vim.print = _G.dd
        end

        -- Create some toggle mappings
        Snacks.toggle.option("spell", { name = "Spelling" }):map("<leader>us")
        Snacks.toggle.option("wrap", { name = "Wrap" }):map("<leader>uw")
        Snacks.toggle.option("relativenumber", { name = "Relative Number" }):map("<leader>uL")
        Snacks.toggle.diagnostics():map("<leader>ud")
        Snacks.toggle.line_number():map("<leader>ul")
        Snacks.toggle
          .option("conceallevel", { off = 0, on = vim.o.conceallevel > 0 and vim.o.conceallevel or 2 })
          :map("<leader>uc")
        Snacks.toggle.treesitter():map("<leader>uT")
        Snacks.toggle.option("background", { off = "light", on = "dark", name = "Dark Background" }):map("<leader>ub")
        Snacks.toggle.inlay_hints():map("<leader>uh")
        Snacks.toggle.dim():map("<leader>uD")

        -- Indent guide toggle uses blink.indent (not snacks.indent)
        vim.keymap.set("n", "<leader>ug", function()
          local ok, indent = pcall(require, "blink.indent")
          if ok then
            indent.enable(not indent.is_enabled())
            vim.notify("Indent Guides: " .. (indent.is_enabled() and "on" or "off"))
          end
        end, { desc = "Toggle Indent Guides" })
      end,
    })
  end,
}
