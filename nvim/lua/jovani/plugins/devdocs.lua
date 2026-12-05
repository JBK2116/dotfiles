-- nvim-devdocs: offline DevDocs documentation browser (original, archived).
-- Downloads devdocs.io docsets, transpiles HTML -> markdown with the treesitter
-- html parser, and exposes a Telescope fuzzy picker with a live preview.
--
-- Verified working end-to-end (install + transpile + per-type entries + preview).
-- Requires telescope.nvim (declared here as a dependency), plenary, and the
-- treesitter html parser (all present on this machine).
--
-- Auto-installs the "mainstream" language list below on load (idempotent; the
-- plugin defers it ~3s after startup and skips already-installed docs).
--
-- NOTE: the slug format here is hyphenated (python-3.13, openjdk-21) — the
-- plugin converts "-" back to "~" internally.

-- NOTE: OpenJDK is intentionally excluded. Its db.json is ~103MB and this
-- plugin downloads + json_decodes + transpiles the whole docset in memory at
-- once, which OOM-killed nvim (~18GB RSS). Java API docs are already covered by
-- jdtls (hover + signature help) in plugins/java.lua.
local devdocs_languages = {
  "python-3.13", -- Python (bump to 3.14/3.15 for newer)
  "go", -- Go
  "javascript", -- JavaScript
  "typescript", -- TypeScript
  "html", -- HTML
  "css", -- CSS
  "docker", -- Docker
}

return {
  "luckasRanarison/nvim-devdocs",
  event = "VeryLazy",
  dependencies = {
    "nvim-lua/plenary.nvim", -- HTTP + file helpers
    { "nvim-telescope/telescope.nvim", tag = "v0.2.2" }, -- picker + preview
    "nvim-treesitter/nvim-treesitter", -- html parser
  },
  keys = {
    { "<leader>dp", "<cmd>DevdocsPickType<cr>", desc = "Open docs (pick type)" },
    { "<leader>do", "<cmd>DevdocsOpenCurrent<cr>", desc = "Docs for current filetype" },
    { "<leader>di", "<cmd>DevdocsInstall<cr>", desc = "Install docs" },
  },
  config = function()
    require("nvim-devdocs").setup({
      ensure_installed = devdocs_languages,
    })

    -- Pick an installed doc type, then browse just that type's entries.
    vim.api.nvim_create_user_command("DevdocsPickType", function()
      local list = require("nvim-devdocs.list")
      local registery = list.get_installed_registery()

      if not registery or #registery == 0 then
        vim.notify("DevDocs: no docs installed yet", vim.log.levels.WARN)
        return
      end

      local pickers = require("telescope.pickers")
      local finders = require("telescope.finders")
      local actions = require("telescope.actions")
      local action_state = require("telescope.actions.state")
      local conf = require("telescope.config").values

      pickers
        .new({}, {
          prompt_title = "DevDocs",
          finder = finders.new_table({
            results = registery,
            entry_maker = function(entry)
              local alias = entry.slug:gsub("~", "-")
              return {
                value = entry,
                display = entry.name,
                ordinal = entry.name .. " " .. alias,
              }
            end,
          }),
          sorter = conf.generic_sorter({}),
          attach_mappings = function(prompt_bufnr)
            actions.select_default:replace(function()
              actions.close(prompt_bufnr)
              local selection = action_state.get_selected_entry()
              if selection then
                local alias = selection.value.slug:gsub("~", "-")
                require("nvim-devdocs").open_doc({ fargs = { alias } })
              end
            end)
            return true
          end,
        })
        :find()
    end, {})
  end,
}
