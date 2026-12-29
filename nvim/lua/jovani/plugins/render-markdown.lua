return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    lazy = false,
    dependencies = { "nvim-tree/nvim-web-devicons" },
    init = function()
      local group = vim.api.nvim_create_augroup("docs_ui", { clear = true })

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
      file_types = { "markdown", "quarto", "rmd", "noice" },
      render_modes = true,
      sign = { enabled = false },

      -- Reveal the raw markdown on the cursor line while editing; conceal it
      -- everywhere else so the rendered view stays clean.
      anti_conceal = {
        enabled = true,
        above = 0,
        below = 0,
        ignore = { code_background = true, sign = true },
      },

      -- Headings: colored text, level conveyed by color (H1..H6) instead of
      -- noisy "H1/H2" glyph icons.
      heading = {
        position = "inline",
        sign = false,
        icons = {},
      },

      -- Code blocks: framed with a thin border and a language label + icon.
      code = {
        style = "full",
        border = "thin",
        left_pad = 1,
        right_pad = 1,
        inline_pad = 1,
        language_icon = true,
        language_name = true,
      },

      bullet = {
        icons = { "●", "○", "◆", "◇" },
        right_pad = 1,
      },

      quote = {
        icon = "▋",
        repeat_linebreak = false,
      },

      checkbox = {
        right_pad = 1,
        custom = {
          todo = { raw = "[-]", rendered = "󰄱 ", highlight = "RenderMarkdownTodo" },
          progress = { raw = "[~]", rendered = "󰦖 ", highlight = "RenderMarkdownInfo" },
          important = { raw = "[!]", rendered = "󰀪 ", highlight = "RenderMarkdownWarn" },
          cancelled = { raw = "[/]", rendered = "󰅖 ", highlight = "RenderMarkdownError" },
        },
      },

      pipe_table = { preset = "round" },

      link = {
        footnote = { enabled = true, superscript = true },
        wiki = { enabled = true },
      },

      inline_highlight = { enabled = true },

      completions = { lsp = { enabled = true } },

      overrides = {
        buftype = {
          -- noice hover floats: always fully rendered
          nofile = { anti_conceal = { enabled = false } },
        },
      },
    },
    keys = {
      { "<leader>mp", "<cmd>RenderMarkdown preview<cr>", desc = "Markdown preview" },
      { "<leader>mt", "<cmd>RenderMarkdown toggle<cr>", desc = "Toggle rendering" },
    },
  },
}
