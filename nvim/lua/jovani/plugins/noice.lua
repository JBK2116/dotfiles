-- Configures noice.nvim, which replaces Neovim's UI for the command line,
-- messages, and popups. Routes the cmdline into a floating popup, sends
-- messages through nvim-notify, styles LSP hover/signature/progress, and
-- filters out noisy "written" and search-count messages.
--
-- Also sanitizes LSP hover content before rendering: unwraps markdown links
-- (ty wraps every type in a [text](file://...) link, which otherwise gets
-- underlined/concealed and breaks bracket/spacing alignment) and fences
-- indented code blocks so they get syntax highlighting.
return {
  "folke/noice.nvim",
  event = "VeryLazy",
  dependencies = {
    "MunifTanjim/nui.nvim",
    "rcarriga/nvim-notify",
  },
  config = function(_, opts)
    require("noice").setup(opts)

    -- Fix escaped characters (u\_id) being rendered without their underscore.
    --
    -- Two noice bugs cause this:
    -- 1. conceal_escape_characters conceals EVERY markdown punctuation char,
    --    including the one after a backslash escape.
    -- 2. Treesitter.highlight conceals the *full* backslash_escape node (the
    --    backslash AND the escaped char) because it ignores the #offset!
    --    directive, which shifts the range end by -1 to keep the escaped char.
    --
    -- Neutralize (1) and re-implement (2) applying the capture offset so only
    -- the backslash is concealed, leaving the escaped character visible.
    require("noice.text.markdown").conceal_escape_characters = function() end

    do
      local TS = require("noice.text.treesitter")
      TS.highlight = function(buf, ns, range, lang)
        lang = TS.get_lang(lang)
        lang = lang == "markdown" and "markdown_inline" or lang
        lang = lang:lower()

        buf = (buf == 0 or buf == nil) and vim.api.nvim_get_current_buf() or buf

        local LanguageTree = require("vim.treesitter.languagetree")
        local opts = { injections = { php = "", html = "" } }
        local parser = LanguageTree.new(buf, lang, opts)
        parser:set_included_regions({ { range } })
        parser:parse(true)

        parser:for_each_tree(function(tstree, tree)
          if not tstree then
            return
          end
          local query = TS.get_query(tree:lang())
          if not query then
            return
          end
          local iter = query:iter_captures(tstree:root(), buf, range[1], range[3])
          for capture, node, metadata in iter do
            local start_row, start_col, end_row, end_col = node:range()
            -- apply the #offset! metadata (e.g. backslash_escape ends at -1)
            local meta = metadata[capture] or {}
            local offset = meta.offset or metadata.offset
            if offset then
              start_row = start_row + (tonumber(offset[1]) or 0)
              start_col = start_col + (tonumber(offset[2]) or 0)
              end_row = end_row + (tonumber(offset[3]) or 0)
              end_col = end_col + (tonumber(offset[4]) or 0)
            end
            local name = query.captures[capture]
            local hl = 0
            if not vim.startswith(name, "_") then
              hl = vim.api.nvim_get_hl_id_by_name("@" .. name .. "." .. lang)
            end
            local is_spell = name == "spell"
            if hl and not is_spell then
              pcall(vim.api.nvim_buf_set_extmark, buf, ns, start_row, start_col, {
                end_line = end_row,
                end_col = end_col,
                hl_group = hl,
                priority = (tonumber(metadata.priority) or 100) + 10,
                conceal = metadata.conceal,
              })
            end
          end
        end)
      end
    end

    -- Wrap runs of 4-space/tab indented lines in a fenced block so they highlight as code.
    local function fence_indented(s, lang)
      local out, in_fence, in_code = {}, false, false
      for _, line in ipairs(vim.split(s, "\n", { plain = true })) do
        if line:match("^%s*```") then
          in_fence = not in_fence
          table.insert(out, line)
        elseif in_fence then
          table.insert(out, line)
        else
          local indented = line:match("^    ") or line:match("^\t")
          if indented and not in_code then
            in_code = true
            table.insert(out, "```" .. lang)
          elseif in_code and line:match("%S") and not indented then
            in_code = false
            table.insert(out, "```")
          end
          if in_code then
            line = line:gsub("^    ", ""):gsub("^\t", "")
          end
          table.insert(out, line)
        end
      end
      if in_code then
        table.insert(out, "```")
      end
      return table.concat(out, "\n")
    end

    -- Unwrap [text](scheme:...) links, innermost first. Leaves generics like
    -- list[int] and subscript-calls like handlers[name](x) untouched.
    local function clean(s, lang)
      s = s:gsub("%[([^%[%]]+)%]%(%a[%w+.-]*:[^%s)]*%)", "%1")
      return fence_indented(s, lang)
    end

    local function clean_contents(c, lang)
      if type(c) == "string" then
        return clean(c, lang)
      elseif type(c) == "table" then
        -- MarkedString { language, value } is already code, leave it alone
        if c.language then
          return c
        end
        if c.value then
          -- MarkupContent { kind, value }
          if c.kind ~= "plaintext" then
            c.value = clean(c.value, lang)
          end
        else
          for i, item in ipairs(c) do
            c[i] = clean_contents(item, lang)
          end
        end
      end
      return c
    end

    -- Intercept hover responses at the client level. Neovim 0.11+ bypasses
    -- vim.lsp.handlers and other hooks, so wrap client.request on attach.
    vim.api.nvim_create_autocmd("LspAttach", {
      callback = function(args)
        local client = vim.lsp.get_client_by_id(args.data.client_id)
        if not client or client._hover_cleaned then
          return
        end
        client._hover_cleaned = true
        local orig = client.request
        client.request = function(self, method, params, handler, bufnr)
          if method == "textDocument/hover" and handler then
            local inner = handler
            handler = function(err, result, ctx, config)
              if result and result.contents then
                local lang = vim.bo[bufnr or args.buf].filetype
                -- never let a cleanup bug break hover: fall back to raw content
                local ok, cleaned = pcall(clean_contents, vim.deepcopy(result.contents), lang)
                if ok then
                  result.contents = cleaned
                end
              end
              return inner(err, result, ctx, config)
            end
          end
          return orig(self, method, params, handler, bufnr)
        end
      end,
    })
  end,

  opts = {
    -- Cmdline
    cmdline = {
      enabled = true,
      view = "cmdline_popup",
      win_options = {
        winhighlight = "NormalFloat:NormalFloat,FloatBorder:FloatBorder",
      },
      format = {
        cmdline = { pattern = "^:", icon = "", lang = "vim" },
        search_down = { view = "cmdline", kind = "search", pattern = "^/", icon = " ", lang = "regex" },
        search_up = { view = "cmdline", kind = "search", pattern = "^%?", icon = " ", lang = "regex" },
        filter = { pattern = "^:%s*!", icon = "", lang = "bash" },
        lua = {
          pattern = { "^:%s*lua%s+", "^:%s*lua%s*=%s*", "^:%s*=%s*" },
          icon = "",
          lang = "lua",
        },
        help = { pattern = "^:%s*he?l?p?%s+", icon = "󰋖" },
        input = { view = "cmdline_input", icon = "󰥻 " },
      },
    },

    -- Messages
    messages = {
      enabled = true,
      view = "notify",
      view_error = "notify",
      view_warn = "notify",
      view_history = "messages",
      view_search = "virtualtext",
    },

    -- LSP
    lsp = {
      progress = {
        enabled = true,
        view = "mini",
      },
      override = {
        ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
        ["vim.lsp.util.stylize_markdown"] = true,
        ["cmp.entry.get_documentation"] = true,
      },
      hover = {
        enabled = true,
        silent = true, -- no message if hover unavailable
      },
      signature = {
        enabled = true,
        auto_open = {
          enabled = true,
          trigger = true,
          luasnip = true,
          throttle = 50,
        },
      },
    },

    -- Presets
    presets = {
      bottom_search = true,
      command_palette = true,
      long_message_to_split = true,
      lsp_doc_border = true,
    },

    -- Routes
    routes = {
      -- swallow SonarLint client mismatch warnings
      {
        filter = {
          event = "notify",
          find = "Cannot find sonarlint client that matches to Java LSP client",
        },
        opts = { skip = true },
      },
      -- swallow logfile stats errors
      {
        filter = {
          event = "msg_show",
          find = "Unable to retrieve stats from logfile",
        },
        opts = { skip = true },
      },
      -- swallow "written" file messages
      {
        filter = { event = "msg_show", find = "%d+L, %d+B" },
        opts = { skip = true },
      },
      -- swallow ty startup/indexing progress
      {
        filter = {
          event = "lsp",
          kind = "progress",
          cond = function(message)
            local client = vim.tbl_get(message.opts, "progress", "client")
            return client == "ty"
          end,
        },
        opts = { skip = true },
      },
      -- swallow search count virtualtext noise
      {
        filter = { event = "msg_show", kind = "search_count" },
        opts = { skip = true },
      },
      -- swallow lint failures on codediff buffers
      {
        filter = {
          event = "notify",
          any = {
            { find = "Linter command" },
            { find = "Error running" },
            { find = "nvim%-lint" },
          },
        },
        opts = { skip = true },
      },
      -- redirect long messages to a split
      {
        filter = { event = "msg_show", min_height = 10 },
        view = "split",
      },
      -- gopls emits this when codediff/fugitive opens a Go buffer with
      -- a non-file:// URI. Skip both notify and lsp event variants.
      {
        filter = {
          event = "notify",
          find = "DocumentURI scheme is not 'file'",
        },
        opts = { skip = true },
      },
      {
        filter = {
          event = "lsp",
          kind = "",
          find = "DocumentURI scheme is not 'file'",
        },
        opts = { skip = true },
      },
    },

    -- Views (overrides)
    views = {
      cmdline_popup = {
        position = { row = "40%", col = "50%" },
        size = { width = 60, height = "auto" },
        border = { style = "rounded" },
        win_options = {
          winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder",
        },
      },
      hover = {
        border = { style = "rounded", padding = { 0, 1 } },
        position = { row = 2, col = 0 },
        size = { max_height = 16, max_width = 140, min_width = 80 },
        win_options = {
          -- conceal off + link groups neutralized: markdown_inline was treating
          -- list[str | Enum] as a shortcut link, concealing brackets and underlining
          winhighlight = table.concat({
            "Normal:NormalFloat",
            "FloatBorder:FloatBorder",
            "@markup.link:Normal",
            "@markup.link.label:Normal",
            "@markup.link.url:Normal",
          }, ","),
          conceallevel = 3,
          concealcursor = "",
          wrap = true,
          linebreak = true,
        },
      },
      mini = {
        win_options = { winblend = 0 },
      },
    },
  },
}
