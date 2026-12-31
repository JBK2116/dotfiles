-- Configures Neogit, a Magit-style git porcelain. <leader>gg opens the status
-- buffer in a tab, where you stage (s), commit (c), push (P), pull (p), branch
-- (b), rebase (r), stash (Z), and more. Pressing <cr> on a file or commit opens
-- it in codediff (integrations.codediff). Keep the default in-buffer
-- keymaps (use_default_keymaps) — they cover staging, discarding, folding,
-- reverse (R), and rename (R) — rather than pinning an older snapshot.
return {
  "NeogitOrg/neogit",
  lazy = true,
  dependencies = { "nvim-lua/plenary.nvim", "esmuellert/codediff.nvim" },
  cmd = "Neogit",
  keys = {
    { "<leader>gg", "<cmd>Neogit<cr>", desc = "Git: Status (Neogit)" },
  },
  opts = {
    -- Window / layout
    kind = "tab",
    floating = {
      relative = "editor",
      width = 0.85,
      height = 0.75,
      style = "minimal",
      border = "rounded",
    },

    -- Graph & commit ordering
    graph_style = "kitty",
    sort_branches = "-committerdate",
    commit_order = "topo",

    -- Diff rendering: word-level + treesitter highlights in hunks
    word_diff_highlight = true,
    treesitter_diff_highlight = true,

    -- Refresh & console behavior
    filewatcher = { enabled = true },
    fetch_after_checkout = true,
    console_timeout = 0, -- show the console immediately (no delay)
    auto_show_console = true,
    auto_close_console = false, -- keep the Git Console open after every command

    -- Safety prompts
    prompt_force_push = true,
    prompt_amend_commit = true,

    -- Status buffer
    disable_line_numbers = true,
    disable_relative_line_numbers = true,
    disable_context_highlighting = false,
    status = {
      show_head_commit_hash = true,
      recent_commit_count = 100,
      HEAD_padding = 10,
      HEAD_folded = false,
      mode_padding = 3,
    },

    -- Commit editor: staged diff in a split, with spell check
    commit_editor = {
      kind = "tab",
      show_staged_diff = true,
      staged_diff_split_kind = "split",
      spell_check = true,
    },

    -- Diff integration — use codediff as the diff viewer
    integrations = { codediff = true },
    diff_viewer = "codediff",

    -- Section fold state: everything visible by default except the rebase todo
    sections = {
      sequencer = { folded = false, hidden = false },
      bisect = { folded = false, hidden = false },
      untracked = { folded = false, hidden = false },
      unstaged = { folded = false, hidden = false },
      staged = { folded = false, hidden = false },
      stashes = { folded = false, hidden = false },
      unpulled_upstream = { folded = false, hidden = false },
      unmerged_upstream = { folded = false, hidden = false },
      unpulled_pushRemote = { folded = false, hidden = false },
      unmerged_pushRemote = { folded = false, hidden = false },
      recent = { folded = false, hidden = false },
      rebase = { folded = true, hidden = false },
    },

    -- Highlight attributes for the status buffer
    highlight = {
      italic = true,
      bold = true,
      underline = true,
    },
  },
  config = function(_, opts)
    require("neogit").setup(opts)

    -- Neogit's console is a terminal buffer, and Neovim "tails" terminal output
    -- whenever the cursor is on the last line. Neogit clears the buffer to a
    -- single line when opening the terminal channel, leaving the cursor on the
    -- last line; incoming output then drags the cursor (and viewport) to the
    -- bottom. Leave a second trailing blank line so line 1 is never the last
    -- line, keeping the console at the top of the command output.
    local Buffer = require("neogit.lib.buffer")
    function Buffer:open_terminal_channel()
      assert(self.chan == nil, "Terminal channel already open")

      self.chan = vim.api.nvim_open_term(self.handle, {})
      assert(self.chan > 0, "Failed to open terminal channel")

      self:unlock()
      self:set_lines(0, -1, false, { "", "" })
      self:lock()
    end
  end,
  init = function()
    vim.api.nvim_create_autocmd("User", {
      pattern = "NeogitPushComplete",
      callback = function()
        require("neogit").dispatch_refresh()
      end,
    })
  end,
}
