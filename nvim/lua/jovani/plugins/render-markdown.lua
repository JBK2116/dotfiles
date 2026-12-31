local function pick_headings()
  local buf = vim.api.nvim_get_current_buf()
  local headings, lookup, fence = {}, {}, nil
  for lnum, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
    local mark = line:match("^%s*(```+)") or line:match("^%s*(~~~+)")
    if mark then
      if not fence then
        fence = mark
      elseif mark:sub(1, 1) == fence:sub(1, 1) and #mark >= #fence then
        fence = nil
      end
    elseif not fence then
      local hashes, title = line:match("^(#+)%s+(.+)")
      if hashes and #hashes <= 6 then
        local text = string.rep("  ", #hashes - 1) .. title
        local item = string.format("%d\t%s", lnum, text)
        table.insert(headings, item)
        lookup[item] = lnum
      end
    end
  end

  if #headings == 0 then
    return
  end

  require("fzf-lua").fzf_exec(headings, {
    prompt = "Headings> ",
    previewer = false,
    fzf_opts = {
      ["--delimiter"] = "\t",
      ["--with-nth"] = "2..",
    },
    actions = {
      ["default"] = function(selected)
        local lnum = lookup[selected[1]]
        if not lnum then
          return
        end
        vim.cmd("normal! m'") -- so <C-o> jumps back
        vim.api.nvim_win_set_cursor(0, { lnum, 0 })
        vim.cmd("normal! zvzt")
      end,
    },
  })
end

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
      { "<leader>mf", pick_headings, desc = "Markdown headings" },
      { "<leader>mp", "<cmd>RenderMarkdown preview<cr>", desc = "Markdown preview" },
      { "<leader>mt", "<cmd>RenderMarkdown toggle<cr>", desc = "Toggle rendering" },
    },
  },
}
