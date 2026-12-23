-- Configures codediff (esmuellert/codediff.nvim), a VSCode-style live code
-- review workspace: side-by-side/inline diffs with line- and character-level
-- highlighting, a git explorer with stage/unstage/discard, history and PR
-- review, and merge-conflict resolution. Neogit hands off diffs here
-- (integrations.codediff). <leader>gd diffs the working tree, <leader>gD
-- against HEAD~1, <leader>gf/<leader>gF browse file/repo history. In a diff
-- view: g? for keymaps, t toggles layout, gc folds unchanged code, ]c/[c next
-- hunk, ]f/[f next file.
return {
  "esmuellert/codediff.nvim",
  lazy = true,
  version = "*", -- latest stable release (prebuilt diff lib is version-matched)
  cmd = "CodeDiff",
  -- Keep code folds OPEN by default in the diff panes. Treesitter folding
  -- (foldmethod=expr) can render folded inside codediff even though the rest
  -- of the editor uses foldenable=false, so re-assert it on open and on every
  -- render (file switch / refresh).
  init = function()
    local group = vim.api.nvim_create_augroup("codediff_open_folds", { clear = true })
    local function open_all_folds(event)
      local tabpage = event.data and event.data.tabpage
      if not tabpage or not vim.api.nvim_tabpage_is_valid(tabpage) then
        return
      end
      for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tabpage)) do
        vim.wo[win].foldenable = false
        vim.wo[win].foldlevel = 99
      end
    end
    vim.api.nvim_create_autocmd("User", {
      group = group,
      pattern = { "CodeDiffOpen", "CodeDiffRender" },
      callback = open_all_folds,
    })
  end,
  keys = {
    { "<leader>gd", "<cmd>CodeDiff<cr>", desc = "Git: Diff working tree" },
    { "<leader>gD", "<cmd>CodeDiff HEAD~1<cr>", desc = "Git: Diff against HEAD~1" },
    { "<leader>gf", "<cmd>CodeDiff history %<cr>", desc = "Git: File history" },
    { "<leader>gf", ":CodeDiff history<cr>", mode = "x", desc = "Git: History of selected lines" },
    { "<leader>gF", "<cmd>CodeDiff history<cr>", desc = "Git: Repo history" },
  },
  opts = {
    diff = {
      layout = "side-by-side", -- matches the old diffview diff2_horizontal
      compute_moves = true, -- moved-code detection
    },
    explorer = {
      position = "left",
      width = 35, -- matches the old diffview panel width
      view_mode = "tree", -- matches the old diffview listing_style
      line_stats = { enabled = true }, -- +N -M per file/group
    },
  },
}
