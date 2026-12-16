-- Snacks.picker implementation of nvim-devdocs' picker interface.
--
-- Replaces lua/nvim-devdocs/pickers.lua (telescope) so the archived plugin runs
-- on Snacks.picker instead of telescope. It is preloaded via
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

-- Fuzzy picker over doc entries, with a markdown preview. Each item shows
-- "[alias] name" and previews the doc's .md file (with treesitter highlighting)
-- via Snacks' built-in file previewer. Enter opens normally; ctrl-v/t/s open in
-- a vertical split / tab / split, matching the old fzf-lua bindings.
local function entry_picker(entries, float)
  local items = {}
  for _, entry in ipairs(entries) do
    table.insert(items, {
      text = string.format("[%s] %s", entry.alias, entry.name),
      file = entry_filepath(entry),
      entry = entry,
    })
  end

  local function open_selected(entry, mode)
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

  local function select(item)
    return item and item.entry or nil
  end

  Snacks.picker.pick({
    title = "DevDocs",
    items = items,
    format = "text",
    preview = "file",
    confirm = function(picker, item)
      picker:close()
      local entry = select(item)
      if entry then
        open_selected(entry)
      end
    end,
    actions = {
      open_vsplit = function(picker, item)
        picker:close()
        local entry = select(item)
        if entry then
          open_selected(entry, "vsplit")
        end
      end,
      open_tab = function(picker, item)
        picker:close()
        local entry = select(item)
        if entry then
          open_selected(entry, "tab")
        end
      end,
      open_split = function(picker, item)
        picker:close()
        local entry = select(item)
        if entry then
          open_selected(entry, "split")
        end
      end,
    },
    win = {
      input = {
        keys = {
          ["<c-v>"] = { "open_vsplit", mode = { "n", "i" } },
          ["<c-t>"] = { "open_tab", mode = { "n", "i" } },
          ["<c-s>"] = { "open_split", mode = { "n", "i" } },
        },
      },
    },
  })
end

-- Simple picker over registry entries (install/uninstall/update).
local function registry_picker(prompt, entries, on_select)
  local items = {}
  for _, entry in ipairs(entries) do
    table.insert(items, {
      text = entry.slug:gsub("~", "-"),
      entry = entry,
    })
  end

  Snacks.picker.pick({
    title = prompt,
    items = items,
    format = "text",
    confirm = function(picker, item)
      picker:close()
      if item and item.entry then
        on_select(item.entry)
      end
    end,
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
