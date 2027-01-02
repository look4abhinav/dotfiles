hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name = "satty-float",
    match = { class = "^(com\\.gabm\\.satty)$" },
    float = true,
    center = true,
    size = { 1200, 800 },
})

hl.window_rule({
    name = "pavucontrol-float",
    match = { class = "^(org\\.pulseaudio\\.pavucontrol)$" },
    float = true,
    center = true,
})

hl.window_rule({
    name = "move-hyprland-run",
    match = { class = "hyprland-run" },
    move = { 20, "monitor_h-120" },
    float = true,
})

-- Chromium/Electron reports Wayland axis deltas ~5.3x larger than GTK/Qt.
hl.window_rule({
    name = "chromium-touchpad-scroll",
    match = { class = "^(google-chrome|chrome-.*|discord|code)$" },
    scroll_touchpad = 0.19,
})

hl.layer_rule({
    name = "lean-bar-glass",
    match = { namespace = "^lean-bar$" },
    blur = true,
    ignore_alpha = 0.35,
    xray = false,
})
