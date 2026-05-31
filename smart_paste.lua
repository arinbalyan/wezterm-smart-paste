-- smart_paste.lua — Paste clipboard images as WSL file paths in WezTerm
--
-- Binds ALT+SHIFT+V to:
--   1. Check if the Windows clipboard contains an image (screenshot, etc.)
--   2. If yes → save it with timestamp to ~/.wezterm-clipimg/
--   3.            → paste the WSL path (quoted) into the terminal
--   4. Auto-delete any .png files older than 7 days (keeps folder tidy)
--   5. If no image → fall through to normal clipboard paste
--
-- Requirements:  WezTerm on Windows + PowerShell (built-in)
--                Pane should be inside WSL for path conversion

local wezterm = require 'wezterm'
local act = wezterm.action

local M = {}

-- ------------------------------------------------------------------
-- PowerShell snippet that:
--   1. Saves clipboard image to ~/.wezterm-clipimg/clipimg_<timestamp>.png
--   2. Deletes any .png files in that dir older than 7 days
--   3. Prints the WSL-formatted file path to stdout
-- ------------------------------------------------------------------
local POWERSHELL_SCRIPT = [[
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

if ([System.Windows.Forms.Clipboard]::ContainsImage()) {
  $img = [System.Windows.Forms.Clipboard]::GetImage()
  $dir = "$env:USERPROFILE\.wezterm-clipimg"

  if (-not (Test-Path $dir)) {
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
  }

  # Timestamped filename — lets you paste multiple images per prompt
  $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
  $winPath = "$dir\clipimg_$timestamp.png"

  try {
    $img.Save($winPath, [System.Drawing.Imaging.ImageFormat]::Png)

    # Convert Windows path → WSL path, lowercase drive letter
    $wslPath = $winPath -replace '^([A-Z]):\\', '/mnt/$1/' -replace '\\', '/'
    $wslPath = $wslPath.ToLower()
    Write-Output $wslPath

    # Auto-cleanup: delete .png files older than 7 days
    $cutoff = (Get-Date).AddDays(-7)
    Get-ChildItem -Path $dir -Filter "clipimg_*.png" | Where-Object {
      $_.LastWriteTime -lt $cutoff
    } | Remove-Item -Force
  } catch {
    Write-Error $_.Exception.Message
  } finally {
    $img.Dispose()
  }
}
]]

-- ------------------------------------------------------------------
-- Run the PowerShell script and return the WSL path, or nil.
-- ------------------------------------------------------------------
local function clipboard_image_to_wsl_path()
  local success, stdout, stderr = wezterm.run_child_process {
    'powershell.exe',
    '-NoProfile',
    '-NonInteractive',
    '-Command',
    POWERSHELL_SCRIPT,
  }

  if success and stdout and #stdout > 0 then
    -- Trim trailing whitespace/newlines from PowerShell output
    return stdout:match('^%s*(.-)%s*$')
  end

  return nil
end

-- ------------------------------------------------------------------
-- Register keybindings.
-- NOTE: call this AFTER config.keys is defined!
-- ------------------------------------------------------------------
function M.apply(config)
  table.insert(config.keys, {
    key = 'V',
    mods = 'ALT|SHIFT',
    action = wezterm.action_callback(function(window, pane)
      local path = clipboard_image_to_wsl_path()

      if path then
        -- Paste the quoted WSL path so the agent can immediately read it
        pane:send_paste('"' .. path .. '"')
        window:toast_notification(
          'Smart Paste',
          '📸 Image saved: ' .. path,
          nil,
          3000
        )
      else
        -- No image in clipboard → normal text paste
        window:perform_action(act.PasteFrom('Clipboard'), pane)
      end
    end),
  })
end

return M
