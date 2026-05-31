# wezterm-smart-paste

**Alt+Shift+V** — paste clipboard images as WSL file paths into WezTerm.

Take a screenshot (`Win+Shift+S`), press `Alt+Shift+V` in your WSL terminal, and the image gets saved to `~/.wezterm-clipimg/` with the WSL path pasted as quoted text — ready for any CLI agent or script to read.

## Demo

```
⏺ Win+Shift+S → snip an area (auto-copies to clipboard)
⏺ Alt+Shift+V (in WezTerm WSL pane)

→ "/mnt/c/users/yourname/.wezterm-clipimg/clipimg_20260531_131531.png"
```

The agent can then `read` that path and see the image.

## Features

-   Detects images in the Windows clipboard via PowerShell
-   Saves as timestamped PNG → paste multiple images in one session
-   **Auto-cleanup** — deletes images older than 7 days (folder never grows unbounded)
-   Falls through to normal paste if clipboard contains only text
-   Zero external dependencies — uses only built-in Windows PowerShell + WezTerm Lua API

## Requirements

-   [WezTerm](https://wezterm.org/) running natively on **Windows**
-   PowerShell (built into Windows)
-   Terminal pane should be inside **WSL** (path is converted `C:\...` → `/mnt/c/...`)

## Installation

### 1. Copy the module

Place `smart_paste.lua` next to your `wezterm.lua` config. WezTerm searches several directories; the most common locations are:

| Location | Used when config is at |
|---|---|
| `~/.config/wezterm/smart_paste.lua` | `~/.config/wezterm/wezterm.lua` |
| `~/.wezterm/smart_paste.lua` | `~/.wezterm.lua` (home dir config) |

### 2. Register it in your config

At the **end** of your `wezterm.lua`, **after** `config.keys` is defined, add:

```lua
local smart_paste = require 'smart_paste'
smart_paste.apply(config)
```

> **Important:** Call `apply()` after `config.keys = { ... }` — the function inserts into the keys table, so it must already exist.

### 3. Reload

`Ctrl+Shift+R` (reload config) or restart WezTerm.

## Usage

1.  Take a screenshot with `Win+Shift+S` (Snipping Tool) — auto-copies to clipboard
2.  Focus your WezTerm WSL pane, press **`Alt+Shift+V`**
3.  The quoted WSL path is pasted — e.g. `"/mnt/c/users/yourname/.wezterm-clipimg/clipimg_20260531_131531.png"`
4.  A toast notification confirms the save

If the clipboard contains text instead of an image, normal paste happens.

## How it works

```
User presses Alt+Shift+V
        │
        ▼
WezTerm Lua (action_callback)
        │
        ▼
wezterm.run_child_process → powershell.exe
        │
        ├── Checks [Clipboard]::ContainsImage()
        ├── If yes:
        │     ├── Saves PNG to %USERPROFILE%\.wezterm-clipimg\clipimg_<timestamp>.png
        │     ├── Converts path: C:\... → /mnt/c/...
        │     ├── Deletes .png files older than 7 days
        │     └── Prints WSL path to stdout
        │
        ▼
Lua reads stdout → pane:send_paste('"/path/to/image.png"')
        │
        ▼
Toast notification 📸 Image saved: /mnt/c/...
```

## File structure

```
wezterm-smart-paste/
├── README.md
├── smart_paste.lua      ← the module
└── example/
    └── wezterm.lua       ← skeleton config showing integration
```

## License

MIT
