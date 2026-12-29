return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    lazy = false,
    dependencies = { "nvim-tree/nvim-web-devicons" },
    init = function()
      local group = vim.api.nvim_create_augroup("docs_ui", { clear = true })

      -- Bordered, readable hover
      vim.api.nvim_create_autocmd("LspAttach", {
        group = group,
        callback = function(ev)
          vim.keymap.set("n", "K", function()
            vim.lsp.buf.hover({ border = "rounded", max_width = 90, max_height = 30 })
          end, { buffer = ev.buf, desc = "Hover docs" })
        end,
      })

      -- Comfortable reading and navigation in real markdown files
      vim.api.nvim_create_autocmd("FileType", {
        group = group,
        pattern = { "markdown", "quarto", "rmd" },
        callback = function(ev)
          if vim.bo[ev.buf].buftype ~= "" then
            return
          end
          vim.opt_local.wrap = true
          vim.opt_local.linebreak = true
          vim.opt_local.breakindent = true
          vim.opt_local.foldmethod = "expr"
          vim.opt_local.foldexpr = "v:lua.vim.treesitter.foldexpr()"
          vim.opt_local.foldlevel = 99
          vim.keymap.set("n", "j", "gj", { buffer = ev.buf })
          vim.keymap.set("n", "k", "gk", { buffer = ev.buf })
        end,
      })
    end,
    ---@module 'render-markdown'
    ---@type render.md.UserConfig
    opts = {
      file_types = { "markdown", "quarto", "rmd" },
      render_modes = true,
      sign = { enabled = false },
      heading = {
        position = "inline",
        icons = { "󰉫 ", "󰉬 ", "󰉭 ", "󰉮 ", "󰉯 ", "󰉰 " },
      },
      code = { border = "thin", right_pad = 1, left_pad = 1, inline_pad = 1 },
      bullet = { right_pad = 1 },
      checkbox = {
        custom = {
          progress = { raw = "[~]", rendered = "󰦖 ", highlight = "RenderMarkdownInfo" },
          important = { raw = "[!]", rendered = "󰀪 ", highlight = "RenderMarkdownWarn" },
          cancelled = { raw = "[/]", rendered = "󰅖 ", highlight = "RenderMarkdownError" },
        },
      },
      pipe_table = { preset = "round" },
      completions = { lsp = { enabled = true } },
      overrides = {
        buftype = {
          -- hover floats: always fully rendered
          nofile = { anti_conceal = { enabled = false } },
        },
      },
    },
    keys = {
      { "<leader>mp", "<cmd>RenderMarkdown preview<cr>", desc = "Markdown preview" },
      { "<leader>mt", "<cmd>RenderMarkdown toggle<cr>", desc = "Toggle rendering" },
    },
  },
  {
    "folke/noice.nvim",
    opts = {
      lsp = {
        hover = { enabled = false },
        signature = { enabled = true },
        override = {
          ["vim.lsp.util.convert_input_to_markdown_lines"] = false,
          ["vim.lsp.util.stylize_markdown"] = false,
          ["cmp.entry.get_documentation"] = false,
        },
      },
    },
  },
}
