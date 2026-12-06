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

local preview_cmd = vim.fn.executable("bat") == 1
    and "bat --color=always --style=plain --paging=never {2}"
  or "cat {2}"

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

-- Fuzzy picker over doc entries, with a markdown preview. Each line is
-- "display\tfilepath"; --with-nth shows only the display, --preview renders
-- field 2 (the file), and fzf outputs the full line on selection.
--
-- Selection is handled via `actions.default` (NOT `fn_selected`): fn_selected
-- receives the raw fzf output where selected[1] is the keybind ("enter"), while
-- actions receive the keybind-stripped entries.
local function entry_picker(entries, float)
  local fzf_lua = require("fzf-lua")
  local lines = {}
  local by_line = {}

  for _, entry in ipairs(entries) do
    local display = string.format("[%s] %s", entry.alias, entry.name)
    local line = display .. "\t" .. entry_filepath(entry)
    table.insert(lines, line)
    by_line[line] = entry
  end

  local function open_selected(selected, mode)
    local entry = by_line[selected[1]]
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

  fzf_lua.fzf_exec(lines, {
    prompt = "DevDocs> ",
    previewer = false, -- use our raw --preview instead of fzf-lua's builtin
    fzf_opts = {
      ["--delimiter"] = "\t",
      ["--with-nth"] = "1", -- show + match the entry name only
      ["--preview"] = preview_cmd, -- preview field 2 = the .md file
    },
    actions = {
      ["default"] = function(selected) open_selected(selected) end,
      ["ctrl-v"] = function(selected) open_selected(selected, "vsplit") end,
      ["ctrl-t"] = function(selected) open_selected(selected, "tab") end,
      ["ctrl-s"] = function(selected) open_selected(selected, "split") end,
    },
  })
end

-- Simple picker over registry entries (install/uninstall/update).
local function registry_picker(prompt, entries, on_select)
  local fzf_lua = require("fzf-lua")
  local lines = {}
  local by_line = {}

  for _, entry in ipairs(entries) do
    local alias = entry.slug:gsub("~", "-")
    table.insert(lines, alias)
    by_line[alias] = entry
  end

  fzf_lua.fzf_exec(lines, {
    prompt = prompt,
    actions = {
      ["default"] = function(selected)
        local entry = by_line[selected[1]]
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
  registry_picker("Install> ", non_installed, function(entry)
    require("nvim-devdocs.operations").install(entry)
  end)
end

M.uninstallation_picker = function()
  local installed = require("nvim-devdocs.list").get_installed_registery()
  if not installed or #installed == 0 then
    return
  end
  registry_picker("Uninstall> ", installed, function(entry)
    require("nvim-devdocs.operations").uninstall(entry.slug:gsub("~", "-"))
  end)
end

M.update_picker = function()
  local updatable = require("nvim-devdocs.list").get_updatable_registery()
  if not updatable or #updatable == 0 then
    return
  end
  registry_picker("Update> ", updatable, function(entry)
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
