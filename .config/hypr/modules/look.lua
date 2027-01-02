hl.config({
    general = {
        gaps_in = 0,
        gaps_out = 0,
        border_size = 1,
        ["col.active_border"] = "rgba(7aa2f7cc)",
        ["col.inactive_border"] = "rgba(2a2d3a88)",
        snap = {
            enabled = true,
            window_gap = 2,
            monitor_gap = 1,
            border_overlap = false,
        },
        resize_on_border = true,
        allow_tearing = false,
        layout = "dwindle",
    },
    render = {
        cm_auto_hdr = 0,
    },
    decoration = {
        rounding = 22,
        rounding_power = 2,
        active_opacity = 1.0,
        inactive_opacity = 1.0,
        shadow = {
            enabled = false,
        },
        blur = {
            enabled = true,
            size = 8,
            passes = 3,
            noise = 0.025,
            vibrancy = 0.22,
            ignore_opacity = true,
            new_optimizations = true,
            xray = true,
        },
    },
    dwindle = {
        preserve_split = true,
    },
    master = {
        new_status = "master",
    },
    misc = {
        force_default_wallpaper = -1,
        disable_hyprland_logo = true,
        allow_session_lock_restore = true,
    },
    ecosystem = {
        no_update_news = true,
        no_donation_nag = true,
    },
})
