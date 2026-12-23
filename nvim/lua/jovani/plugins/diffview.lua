-- Configures diffview+ (dlyongemallo/diffview-plus.nvim), the maintained fork
-- of sindrets/diffview.nvim. Single-tabpage interface to browse diffs for all
-- modified files, file history, and merge conflicts. Neogit opens diffs here
-- (integrations.diffview), and gitsigns refreshes the file panel on index
-- changes. Press g? in any diffview buffer for its keymaps.
return {
  "dlyongemallo/diffview-plus.nvim",
  lazy = true,
  version = "*", -- pinned to latest stable release
  dependencies = { "nvim-tree/nvim-web-devicons" },
  cmd = {
    "DiffviewOpen",
    "DiffviewFileHistory",
    "DiffviewDiffFiles",
    "DiffviewDiffDirs",
    "DiffviewMergeFiles",
    "DiffviewClose",
    "DiffviewToggleFiles",
    "DiffviewFocusFiles",
    "DiffviewRefresh",
  },
  keys = {
    { "<leader>gd", "<cmd>DiffviewOpen<cr>", desc = "Git: Diff working tree" },
    { "<leader>gD", "<cmd>DiffviewOpen HEAD~1<cr>", desc = "Git: Diff against HEAD~1" },
    { "<leader>gf", "<cmd>DiffviewFileHistory %<cr>", desc = "Git: File history" },
    { "<leader>gf", ":DiffviewFileHistory<cr>", mode = "x", desc = "Git: History of selected lines" },
    { "<leader>gF", "<cmd>DiffviewFileHistory<cr>", desc = "Git: Repo history" },
  },
  opts = {
    enhanced_diff_hl = true, -- word-level diff highlighting
    use_icons = true, -- devicons in the file panel
    view = {
      -- disable_diagnostics turns off LSP diagnostics in the diff buffers
      -- (they re-enable when you leave the view's tab)
      default = { layout = "diff2_horizontal", disable_diagnostics = true },
      merge_tool = { layout = "diff3_horizontal", disable_diagnostics = true }, -- 3-way merge conflict view
      file_history = { layout = "diff2_horizontal", disable_diagnostics = true },
    },
    file_panel = {
      listing_style = "tree",
      win_config = {
        position = "left",
        width = 35,
      },
    },
  },
}
