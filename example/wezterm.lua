-- example/wezterm.lua — skeleton config showing how to use smart_paste
--
-- Drop smart_paste.lua next to this file, reload (Ctrl+Shift+R),
-- and Alt+Shift+V will paste clipboard image paths into WSL.

local wezterm = require 'wezterm'
local config = wezterm.config_builder()

-- ── your config here ──────────────────────────────────────────

config.font_size = 14.0
config.default_domain = 'WSL:Ubuntu'

config.keys = {
  -- your keybindings…
}

-- ── smart-paste (MUST go after config.keys is populated) ─────
local smart_paste = require 'smart_paste'
smart_paste.apply(config)

return config
