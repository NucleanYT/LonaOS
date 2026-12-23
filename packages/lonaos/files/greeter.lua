-- Hyprland for the login screen: no windows, no shortcuts, only the login screen itself.
local layout, options = "us", ""
local f = io.open("/etc/X11/xorg.conf.d/00-keyboard.conf")
if f then
    local t = f:read("*a"); f:close()
    layout  = t:match('"XkbLayout"%s+"([a-z,]+)"') or layout
    options = t:match('"XkbOptions"%s+"([a-z_:,]+)"') or options
end
if not (("," .. layout .. ","):find(",us,") or ("," .. layout .. ","):find(",gb,")) then layout = "us," .. layout; options = "grp:alt_shift_toggle" end
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
hl.env("XCURSOR_THEME", "Lona"); hl.env("XCURSOR_SIZE", "24"); hl.env("HYPRCURSOR_THEME", "Lona"); hl.env("HYPRCURSOR_SIZE", "24")
hl.config({
    general = { gaps_in = 0, gaps_out = 0, border_size = 0 },
    decoration = { rounding = 0, shadow = { enabled = false }, blur = { enabled = false } },
    animations = { enabled = false },
    misc = { disable_hyprland_logo = true, disable_splash_rendering = true, force_default_wallpaper = 0, background_color = "rgb(000000)", disable_xdg_env_checks = true },
    input = { kb_layout = layout, kb_options = options, touchpad = { natural_scroll = true, tap_to_click = true } },
})
hl.on("hyprland.start", function()
    -- when the login screen is done (or if it ever fails), Hyprland goes too, and greetd starts what comes next
    hl.exec_cmd("sh -c 'qs -n -p /usr/share/lode/shell/Greeter.qml; hyprctl dispatch \"hl.dsp.exit()\"'")
end)
