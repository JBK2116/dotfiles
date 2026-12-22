return {
  "nickjvandyke/opencode.nvim",
  config = function()
    vim.o.autoread = true -- reload buffers opencode edits

    local oc = function()
      return require("opencode")
    end
    local map = vim.keymap.set

    -- Mention a motion / visual range in the OpenCode prompt (expr; dot-repeatable).
    map({ "n", "x" }, "<leader>ar", function()
      return oc().operator()
    end, { desc = "Mention range to OpenCode", expr = true })

    -- Mention the current line in the OpenCode prompt.
    map("n", "<leader>al", function()
      return oc().operator() .. "_"
    end, { desc = "Mention line to OpenCode", expr = true })

    -- Mention the whole current file in the OpenCode prompt.
    map("n", "<leader>af", function()
      local path = vim.api.nvim_buf_get_name(0)
      if path ~= "" then
        oc().mention(path)
      end
    end, { desc = "Mention file to OpenCode" })

    -- Toggle the OpenCode TUI in a terminal. A non-leader key is used for
    -- terminal mode so typing `<leader>` inside the TUI isn't delayed while
    -- Neovim waits to see if it's the mapping.
    map({ "n", "t" }, "<C-.>", function()
      require("snacks.terminal").toggle("opencode")
    end, { desc = "Toggle OpenCode" })

    -- Alias for normal-mode muscle memory.
    map("n", "<leader>at", function()
      require("snacks.terminal").toggle("opencode")
    end, { desc = "Toggle OpenCode" })
  end,
}
