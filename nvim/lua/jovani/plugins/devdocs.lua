-- nvim-devdocs: offline DevDocs documentation browser (original, archived).
-- Downloads devdocs.io docsets, transpiles HTML -> markdown with the treesitter
-- html parser, and exposes a fuzzy picker with a live preview.
--
-- The plugin's pickers are telescope-based, so we swap them for an fzf-lua
-- implementation (lua/jovani/devdocs_fzf_pickers.lua) that is preloaded before
-- the plugin loads. telescope.nvim is therefore NOT required at all.
--
-- Auto-installs the "mainstream" language list below on load (idempotent; the
-- plugin defers it ~3s after startup and skips already-installed docs).
--
-- NOTE: the slug format here is hyphenated (python-3.13) — the plugin converts
-- "-" back to "~" internally.

-- NOTE: OpenJDK is intentionally excluded. Its db.json is ~103MB and this
-- plugin downloads + json_decodes + transpiles the whole docset in memory at
-- once, which OOM-killed nvim (~18GB RSS). Java API docs are already covered by
-- jdtls (hover + signature help) in plugins/java.lua.
local devdocs_languages = {
  "python-3.15", -- Python (bump to 3.14/3.15 for newer)
  "go", -- Go
  "javascript", -- JavaScript
  "typescript", -- TypeScript
  "html", -- HTML
  "css", -- CSS
  "docker-19", -- Docker
}

return {
  "luckasRanarison/nvim-devdocs",
  event = "VeryLazy",
  dependencies = {
    "nvim-lua/plenary.nvim", -- HTTP + file helpers
    "ibhagwan/fzf-lua", -- picker (replaces telescope)
    "nvim-treesitter/nvim-treesitter", -- html parser
  },
  keys = {
    { "<leader>dp", "<cmd>DevdocsPickType<cr>", desc = "Open docs (pick type)" },
    { "<leader>do", "<cmd>DevdocsOpenCurrent<cr>", desc = "Docs for current filetype" },
    { "<leader>di", "<cmd>DevdocsInstall<cr>", desc = "Install docs" },
  },
  config = function()
    -- Swap the plugin's telescope pickers for our fzf-lua implementation before
    -- the plugin loads, so its own telescope file is never required.
    package.loaded["nvim-devdocs.pickers"] = require("jovani.devdocs_fzf_pickers")

    require("nvim-devdocs").setup({
      ensure_installed = devdocs_languages,
      filetypes = {
        java = "openjdk", -- Java docs are under the "openjdk" slug
      },
    })

    -- The plugin's get_doc_variants matches slugs by naive prefix
    -- (startswith), so "java" incorrectly matches "javascript" and an empty
    -- filetype (blank scratch buffer) matches everything. Override it to match
    -- the exact slug or a "name~version" variant only.
    local list = require("nvim-devdocs.list")
    local fs = require("nvim-devdocs.fs")
    list.get_doc_variants = function(name)
      if not name or name == "" then
        return {}
      end
      local registery = fs.read_registery()
      if not registery then
        return {}
      end
      local variants = {}
      for _, entry in ipairs(registery) do
        if entry.slug == name or vim.startswith(entry.slug, name .. "~") then
          local alias = entry.slug:gsub("~", "-")
          table.insert(variants, alias)
        end
      end
      return variants
    end

    -- Pick an installed doc type, then browse just that type's entries.
    vim.api.nvim_create_user_command("DevdocsPickType", function()
      local registery = require("nvim-devdocs.list").get_installed_registery()
      if not registery or #registery == 0 then
        vim.notify("DevDocs: no docs installed yet", vim.log.levels.WARN)
        return
      end

      local by_display = {}
      for _, entry in ipairs(registery) do
        local display = entry.name
        if entry.version and entry.version ~= "" then
          display = display .. " " .. entry.version
        end
        by_display[display] = entry.slug:gsub("~", "-")
      end

      local displays = vim.tbl_keys(by_display)
      table.sort(displays)

      vim.ui.select(displays, { prompt = "DevDocs> " }, function(choice)
        if choice then
          require("nvim-devdocs").open_doc({ fargs = { by_display[choice] } })
        end
      end)
    end, {})
  end,
}
