-- fzf-lua implementation of nvim-devdocs' picker interface.
--
-- Replaces lua/nvim-devdocs/pickers.lua (telescope) so the archived plugin runs
-- on fzf-lua instead of telescope. It is preloaded via
-- `package.loaded["nvim-devdocs.pickers"]` in plugins/devdocs.lua *before*
-- `require("nvim-devdocs").setup()` runs, so the plugin's own telescope file is
-- never loaded and telescope.nvim is not required.
--
-- Exposes the same 5 functions the plugin's init.lua calls:
--   installation_picker(), uninstallation_picker(), update_picker(),
--   open_picker(entries, float), open_picker_alias(alias, float)

local M = {}

-- Doc pages are stored as <data>/devdocs/docs/<alias>/<file>.md where <file> is
-- the first comma-separated field of the entry's path.
local function entry_filepath(entry)
  local file = vim.split(entry.path, ",")[1]
  return vim.fn.stdpath("data") .. "/devdocs/docs/" .. entry.alias .. "/" .. file .. ".md"
end

local function open_doc(entry, float)
  local operations = require("nvim-devdocs.operations")
  local state = require("nvim-devdocs.state")
  local bufnr = vim.api.nvim_create_buf(false, true)
  local lines = operations.read_entry(entry)
  vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
  state.set("last_mode", float and "float" or "normal")
  operations.open(entry, bufnr, float)
end

-- Previewer that resolves a display line ("[alias] name") back to its .md file
-- and hands it to fzf-lua's builtin buffer/file previewer. Render-markdown stays
-- off here: generated DevDocs pages can be multi-megabyte and rendering them on
-- every picker selection can lock up Neovim.
local function make_previewer(lookup)
  local builtin = require("fzf-lua.previewer.builtin")
  local DevdocsPreviewer = builtin.buffer_or_file:extend()
  DevdocsPreviewer.render_markdown = { enabled = false, filetypes = { ["markdown"] = true } }

  function DevdocsPreviewer:new(o, opts, fzf_win)
    DevdocsPreviewer.super.new(self, o, opts, fzf_win)
    setmetatable(self, DevdocsPreviewer)
    return self
  end

  function DevdocsPreviewer:parse_entry(entry_str)
    local entry = lookup[entry_str]
    if entry then
      return { path = entry_filepath(entry), line = 1, col = 1 }
    end
  end

  return DevdocsPreviewer
end

-- Fuzzy picker over doc entries, with a markdown preview. Each item shows
-- "[alias] name" and previews the doc's .md file. Enter opens normally;
-- ctrl-v/t/s open in a vertical split / tab / split, matching the old bindings.
local function entry_picker(entries, float)
  local fzf_lua = require("fzf-lua")

  local items, lookup = {}, {}
  for _, entry in ipairs(entries) do
    local text = string.format("[%s] %s", entry.alias, entry.name)
    items[#items + 1] = text
    lookup[text] = entry
  end

  local function open_selected(text, mode)
    local entry = lookup[text]
    if not entry then
      return
    end
    require("nvim-devdocs.state").set("current_doc", entry.alias)
    if mode == "vsplit" then
      vim.cmd("vsplit")
    elseif mode == "tab" then
      vim.cmd("tabnew")
    elseif mode == "split" then
      vim.cmd("split")
    end
    open_doc(entry, float)
  end

  fzf_lua.fzf_exec(items, {
    prompt = "DevDocs> ",
    previewer = make_previewer(lookup),
    actions = {
      ["default"] = function(selected)
        open_selected(selected[1])
      end,
      ["ctrl-v"] = function(selected)
        open_selected(selected[1], "vsplit")
      end,
      ["ctrl-t"] = function(selected)
        open_selected(selected[1], "tab")
      end,
      ["ctrl-s"] = function(selected)
        open_selected(selected[1], "split")
      end,
    },
  })
end

-- Simple picker over registry entries (install/uninstall/update).
local function registry_picker(prompt, entries, on_select)
  local fzf_lua = require("fzf-lua")

  local items, lookup = {}, {}
  for _, entry in ipairs(entries) do
    local text = entry.slug:gsub("~", "-")
    items[#items + 1] = text
    lookup[text] = entry
  end

  fzf_lua.fzf_exec(items, {
    prompt = prompt .. "> ",
    previewer = false,
    actions = {
      ["default"] = function(selected)
        local entry = lookup[selected[1]]
        if entry then
          on_select(entry)
        end
      end,
    },
  })
end

M.installation_picker = function()
  local non_installed = require("nvim-devdocs.list").get_non_installed_registery()
  if not non_installed or #non_installed == 0 then
    return
  end
  registry_picker("Install", non_installed, function(entry)
    require("nvim-devdocs.operations").install(entry)
  end)
end

M.uninstallation_picker = function()
  local installed = require("nvim-devdocs.list").get_installed_registery()
  if not installed or #installed == 0 then
    return
  end
  registry_picker("Uninstall", installed, function(entry)
    require("nvim-devdocs.operations").uninstall(entry.slug:gsub("~", "-"))
  end)
end

M.update_picker = function()
  local updatable = require("nvim-devdocs.list").get_updatable_registery()
  if not updatable or #updatable == 0 then
    return
  end
  registry_picker("Update", updatable, function(entry)
    require("nvim-devdocs.operations").install_args({ entry.slug:gsub("~", "-") }, true, true)
  end)
end

M.open_picker = function(entries, float)
  entry_picker(entries, float)
end

M.open_picker_alias = function(alias, float)
  local entries = require("nvim-devdocs.list").get_doc_entries({ alias })
  if not entries then
    return
  end
  if #entries == 0 then
    require("nvim-devdocs.log").error(alias .. " documentation is not installed")
  else
    require("nvim-devdocs.state").set("current_doc", alias)
    entry_picker(entries, float)
  end
end

return M
