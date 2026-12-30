-- Window and layer rules.

hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name = "fix-xwayland-drags",
    match = {
        class = "^$",
        title = "^$",
        xwayland = true,
        float = true,
        fullscreen = false,
        pin = false,
    },
    no_focus = true,
})

hl.window_rule({
    name = "quickshell-settings",
    match = {
        class = "^(org\\.quickshell)$",
        title = "^(Settings)$",
    },
    float = true,
    center = true,
    size = { 980, 680 },
})

hl.window_rule({
    name = "quickshell-keys",
    match = {
        class = "^(org\\.quickshell)$",
        title = "^(Keys)$",
    },
    float = true,
    center = true,
    size = { 1240, 820 },
})

hl.window_rule({
    name = "quickshell-wallpapers",
    match = {
        class = "^(org\\.quickshell)$",
        title = "^(Wallpapers)$",
    },
    float = true,
    center = true,
    size = { 1200, 760 },
})

hl.window_rule({
    name = "imv-float",
    match = { class = "^(imv)$" },
    float = true,
    center = true,
    size = "monitor_w*0.7 monitor_h*0.7",
})

hl.window_rule({
    name = "satty-float",
    match = { class = "^(com\\.gabm\\.satty)$" },
    float = true,
    center = true,
    size = { 1200, 800 },
})

hl.window_rule({
    name = "shell-terminal",
    match = { class = "^(impasto-packages|impasto-update|com\\.impasto\\.packages|com\\.impasto\\.update)$" },
    float = true,
    center = true,
    size = { 1000, 620 },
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

-- Blur behind desktop widgets only where pixels are opaque enough so the
-- wallpaper is not blurred everywhere.
hl.layer_rule({
    name = "impasto-desktop-blur",
    match = { namespace = "^(impasto-desktop)$" },
    blur = true,
    ignore_alpha = 0.12,
})
