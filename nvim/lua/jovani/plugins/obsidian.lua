-- obsidian.nvim (community fork, actively maintained): Obsidian vault
-- integration for Neovim. Provides note creation, wiki-link navigation,
-- backlinks, tags, ripgrep-powered full-text search, template insertion, and
-- renaming with automatic backlink updates. Uses Snacks.picker for all pickers
-- and LSP completion (rendered by blink.cmp) for notes/tags/links.
--
return {
  "obsidian-nvim/obsidian.nvim",
  version = "*", -- latest stable release
  lazy = true,
  ft = "markdown",
  dependencies = {
    "folke/snacks.nvim", -- picker backend
  },
  ---@module "obsidian"
  ---@type obsidian.config.ClientOpts
  opts = {
    -- Use the new `Obsidian <subcommand>` commands (e.g. `Obsidian backlinks`)
    -- instead of the deprecated `ObsidianBacklinks` legacy commands.
    legacy_commands = false,

    workspaces = {
      {
        name = "notes",
        path = "~/Applications/obsidian/", -- NOTE: This must match the system path
      },
    },

    -- Pickers use Snacks
    picker = {
      name = "snacks.picker",
      -- Optional: configure picker mappings
      note_mappings = {
        new = "<C-x>",
        insert_link = "<C-l>",
      },
    },

    -- Completion is LSP-based (blink.cmp renders it)
    completion = {
      min_chars = 2,
    },

    -- Templates: stored in a "TEMPLATES" folder in the vault
    templates = {
      folder = "TEMPLATES",
      date_format = "%Y-%m-%d",
      time_format = "%H:%M",
    },

    -- New notes go into the vault root (or "notes" subdir if configured per workspace)
    new_notes_location = "current_dir",

    -- Use Obsidian-style wiki links: [[note]]
    link = {
      style = "wiki",
    },

    -- Disable built-in UI: render-markdown.nvim handles all markdown rendering
    ui = {
      enabled = false,
    },

    -- Disable frontmatter management (keep YAML untouched)
    frontmatter = {
      enabled = false,
    },
  },

  -- Lazy-load via these commands (available immediately after any markdown buffer opens)
  keys = {
    { "<leader>on", "<cmd>Obsidian new<cr>", desc = "New note" },
    { "<leader>ot", "<cmd>Obsidian template<cr>", desc = "Insert template" },
    { "<leader>os", "<cmd>Obsidian search<cr>", desc = "Search vault" },
    { "<leader>oq", "<cmd>Obsidian quick_switch<cr>", desc = "Quick switch" },
    { "<leader>ob", "<cmd>Obsidian backlinks<cr>", desc = "Backlinks" },
    { "<leader>ol", "<cmd>Obsidian links<cr>", desc = "Outgoing links" },
    { "<leader>of", "<cmd>Obsidian follow_link<cr>", desc = "Follow link" },
    { "<leader>og", "<cmd>Obsidian tags<cr>", desc = "Browse tags" },
    { "<leader>or", "<cmd>Obsidian rename<cr>", desc = "Rename note" },
    { "<leader>ox", "<cmd>Obsidian toggle_checkbox<cr>", desc = "Toggle checkbox" },
  },
}
