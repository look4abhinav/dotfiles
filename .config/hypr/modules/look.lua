-- Appearance: gaps, rounding, blur, layouts, and optional hyprglass plugin.

hl.config({
    general = {
        gaps_in = 1,
        gaps_out = 1,
        border_size = 0,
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
            range = 14,
            render_power = 3,
        },
        blur = {
            enabled = true,
            size = 6,
            passes = 2,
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

-- Optional hyprglass plugin (toggled from Quickshell Settings > Appearance).
if hl.plugin.hyprglass ~= nil then
    hl.plugin.hyprglass.config({
        enabled = false,
        blur_strength = 0.7,
        refraction_strength = 1.0,
        chromatic_aberration = 0.6,
        fresnel_strength = 1.0,
        specular_strength = 1.0,
        edge_thickness = 0.10,
        lens_distortion = 0.3,
        tint_color = 0x8899aa11,
        dark = {
            brightness = 1.0,
            contrast = 1.0,
            saturation = 0.9,
            adaptive_dim = 0.0,
        },
    })
end
