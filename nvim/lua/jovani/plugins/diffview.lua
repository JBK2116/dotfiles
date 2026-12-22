-- Configures diffview+ (dlyongemallo/diffview-plus.nvim), the maintained fork
-- of sindrets/diffview.nvim. In-editor diff browser: a file panel of all
-- changed files, side-by-side diffs, file history, and a merge-conflict tool.
-- Complements lazygit (<leader>gg), which handles staging/committing/pushing;
-- diffview watches the index (watch_index) so it refreshes after lazygit
-- changes it. Press g? in any diffview buffer for its keymaps.
return {
  "dlyongemallo/diffview-plus.nvim",
  lazy = true,
  dependencies = { "nvim-tree/nvim-web-devicons" },
  cmd = {
    "DiffviewOpen",
    "DiffviewFileHistory",
    "DiffviewDiffFiles",
    "DiffviewMergeFiles",
    "DiffviewClose",
    "DiffviewToggleFiles",
    "DiffviewFocusFiles",
    "DiffviewRefresh",
  },
  keys = {
    { "<leader>gd", "<cmd>DiffviewOpen<cr>", desc = "Git: Diff current changes" },
    { "<leader>gD", "<cmd>DiffviewOpen HEAD~1<cr>", desc = "Git: Diff against HEAD~1" },
    { "<leader>gf", "<cmd>DiffviewFileHistory %<cr>", desc = "Git: File history" },
    { "<leader>gf", ":DiffviewFileHistory<cr>", mode = "x", desc = "Git: History of selected lines" },
    { "<leader>gF", "<cmd>DiffviewFileHistory<cr>", desc = "Git: Repo history" },
  },
  opts = {
    enhanced_diff_hl = true, -- word-level diff highlighting
    use_icons = true,        -- devicons in the file panel
    watch_index = true,      -- refresh when lazygit/gitsigns change the index
    view = {
      default = { layout = "diff2_horizontal" },
      merge_tool = { layout = "diff3_horizontal" }, -- merge conflict view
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
