-- Speak Selection shortcuts. Loaded from ~/.config/hypr/hyprland.lua.

-- Read highlighted text aloud, like Option+Esc on a Mac. Press again to stop.
-- Apps open their menu when Alt is pressed and released by itself, and they never
-- see the Escape. Tapping Ctrl (code:37) while Alt is still down prevents that.
o.bind("ALT + ESCAPE", "Speak selection", function()
  hl.dispatch(hl.dsp.send_key_state({ mods = "ALT", key = "code:37", state = "down" }))
  hl.dispatch(hl.dsp.send_key_state({ mods = "ALT", key = "code:37", state = "up" }))
  hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/speak-selection")
end)

-- Select all the text in the window and read it aloud. Press again to stop.
o.bind("ALT + SHIFT + ESCAPE", "Speak all text in window", function()
  hl.dispatch(hl.dsp.send_key_state({ mods = "ALT SHIFT", key = "code:37", state = "down" }))
  hl.dispatch(hl.dsp.send_key_state({ mods = "ALT SHIFT", key = "code:37", state = "up" }))
  hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/speak-selection all")
end)
