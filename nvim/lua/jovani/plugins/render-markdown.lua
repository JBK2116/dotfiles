return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    lazy = false,
    dependencies = { "nvim-tree/nvim-web-devicons" },
    init = function()
      local group = vim.api.nvim_create_augroup("docs_ui", { clear = true })

      -- Bordered hover, sized to the screen
      vim.api.nvim_create_autocmd("LspAttach", {
        group = group,
        callback = function(ev)
          vim.keymap.set("n", "K", function()
            vim.lsp.buf.hover({
              border = "rounded",
              max_width = math.floor(vim.o.columns * 0.8),
              max_height = math.floor(vim.o.lines * 0.8),
            })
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
      on = {
        -- resize the hover popup to fit the rendered text
        render = function(ctx)
          vim.schedule(function()
            if not vim.api.nvim_buf_is_valid(ctx.buf) then
              return
            end
            for _, win in ipairs(vim.fn.win_findbuf(ctx.buf)) do
              if vim.w[win]["textDocument/hover"] then
                local width = 40 -- minimum
                for _, line in ipairs(vim.api.nvim_buf_get_lines(ctx.buf, 0, -1, false)) do
                  width = math.max(width, vim.fn.strdisplaywidth(line) + 2) -- code padding
                end
                vim.api.nvim_win_set_width(win, math.min(width, math.floor(vim.o.columns * 0.8)))

                local height = vim.api.nvim_win_text_height(win, {}).all
                local max = math.floor(vim.o.lines * 0.8)
                vim.api.nvim_win_set_height(win, math.max(1, math.min(height, max)))
              end
            end
          end)
        end,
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
