-- Disable netrw (nvim-tree replaces it)
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

require("jovani.core.init")
require("jovani.lazy")
require("jovani.lsp")

-- Auto-save on insert leave or normal-mode text change. The autosave flag lets
-- other hooks (e.g. the LSP code-action-on-save) tell an autosave apart from an
-- explicit :w, so they can skip the heavier actions on autosave.
vim.api.nvim_create_autocmd({ "InsertLeave", "TextChanged" }, {
  pattern = "*",
  callback = function()
    vim.g.autosave = true
    vim.cmd("silent! write")
    vim.g.autosave = false
  end,
  nested = true,
})

