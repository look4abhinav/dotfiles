-- Input: keyboard, touchpad, gestures, and optional dynamic cursors plugin.

hl.config({
    input = {
        kb_layout = "us",
        kb_variant = "",
        kb_model = "",
        kb_options = "",
        kb_rules = "",
        follow_mouse = 1,
        sensitivity = 0,
        repeat_delay = 300,
        repeat_rate = 40,
        touchpad = {
            natural_scroll = true,
            scroll_factor = 1.0,
        },
        accel_profile = "flat",
    },
    cursor = {
        inactive_timeout = 5,
    },
})

if hl.plugin.dynamic_cursors ~= nil then
    hl.config({
        plugin = {
            dynamic_cursors = {
                mode = "none",
                shake = {
                    enabled = true,
                    threshold = 4.0,
                    base = 3.0,
                    speed = 0.0,
                    influence = 0.0,
                    timeout = 500,
                },
            },
        },
    })
end

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace",
})
