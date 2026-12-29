-- Neovide-only runtime settings. Neovide defines g:neovide = true, so this
-- whole file is skipped when running inside a terminal.
if not vim.g.neovide then
  return
end

-- Cursor: smooth but subtle — short animation, small trail, no particles.
vim.g.neovide_cursor_animation_length = 0.05
vim.g.neovide_cursor_trail_size = 0.3
vim.g.neovide_cursor_vfx_mode = ""
vim.g.neovide_cursor_animate_in_insert_mode = false
vim.g.neovide_cursor_animate_command_line = true

-- Smooth scrolling (snappier than the 0.3s default).
vim.g.neovide_scroll_animation_length = 0.2

-- Layout: flush the statusline to the bottom edge.
-- 1. Hide the native command line (noice renders it in a floating popup), so
--    the statusline doesn't float above a dead one-row strip.
vim.o.cmdheight = 0
-- 2. Fill the fractional leftover below the grid (a window height rarely
--    divides evenly into grid rows) with the statusline background, so it
--    reaches the bottom cleanly instead of leaving a default-colored sliver.
vim.g.neovide_fill_bottom_background = true

-- Window: start fullscreen (borderless "windowed fullscreen"), and remember
-- the windowed size/position for when fullscreen is toggled off.
vim.g.neovide_fullscreen = true
vim.g.neovide_remember_window_size = true

-- Dark title bar to match the dark editor (GNOME client-side decorations).
vim.g.neovide_theme = "dark"

-- Toggle fullscreen with F11, matching kitty's fullscreen binding.
vim.keymap.set("n", "<F11>", function()
  vim.g.neovide_fullscreen = not vim.g.neovide_fullscreen
end, { desc = "Toggle Neovide fullscreen" })
