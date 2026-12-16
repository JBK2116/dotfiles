-- Configures refactoring.nvim: tree-sitter + LSP powered code refactorings
-- (extract function/variable, inline function/variable, extract block,
-- extract block-to-function, extract-to-file). A single "Refactor This" menu
-- (IntelliJ Ctrl+Alt+Shift+T style) is bound to <leader>rr; the list is
-- filtered to what's valid at the cursor/selection and opens in Snacks.picker
-- (registered as vim.ui.select). Neovim 0.13 bundles async, so no async.nvim
-- dependency is needed.
return {
  "ThePrimeagen/refactoring.nvim",
  dependencies = { "nvim-treesitter/nvim-treesitter" },
  keys = {
    {
      "<leader>rr",
      function()
        require("refactoring").select_refactor()
      end,
      mode = { "n", "x" },
      desc = "Refactor This",
    },
  },
  config = function()
    require("refactoring").setup()
  end,
}
