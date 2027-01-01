local apps = require("modules.programs")
local mod = "SUPER"
local home = os.getenv("HOME") or ""

hl.config({
    binds = {
        workspace_back_and_forth = true,
    },
})

-- Applications
hl.bind(mod .. " + Return", hl.dsp.exec_cmd(apps.terminal), { description = "Open terminal" })
hl.bind(mod .. " + E", hl.dsp.exec_cmd(apps.file_manager), { description = "Open file manager" })
hl.bind(mod .. " + B", hl.dsp.exec_cmd(apps.browser), { description = "Open browser" })
hl.bind(mod .. " + SHIFT + B", hl.dsp.exec_cmd(apps.browser .. " --private-window"), { description = "Open private browser" })
hl.bind(mod .. " + SHIFT + H", hl.dsp.exec_cmd(home .. "/.local/bin/herdr-app"), { description = "Open herdr" })
hl.bind(mod .. " + M", hl.dsp.exec_cmd(apps.signal), { description = "Open Signal" })

-- Push-to-talk dictation
hl.bind(mod .. " + R", hl.dsp.exec_cmd(home .. "/.config/hypr/custom/hyprvoice.sh start"))
hl.bind(mod .. " + R", hl.dsp.exec_cmd(home .. "/.config/hypr/custom/hyprvoice.sh stop"), { release = true })

-- Windows
local FLOAT_FRACTION = 0.6

local function float_centred()
    local window = hl.get_active_window()
    if not window then
        return
    end
    local was_floating = window.floating
    hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
    if was_floating then
        return
    end
    local monitor = hl.get_active_monitor()
    if not monitor then
        return
    end
    local scale = monitor.scale or 1
    hl.dispatch(hl.dsp.window.resize({
        x = math.floor(monitor.width / scale * FLOAT_FRACTION),
        y = math.floor(monitor.height / scale * FLOAT_FRACTION),
        exact = true,
    }))
    hl.dispatch(hl.dsp.window.center())
end

local function flip_split()
    local workspace = hl.get_active_workspace()
    local layout = workspace and workspace.tiled_layout
    if layout == "dwindle" then
        hl.dispatch(hl.dsp.layout("togglesplit"))
    elseif layout == "master" then
        hl.dispatch(hl.dsp.layout("orientationnext"))
    end
end

hl.bind(mod .. " + Q", hl.dsp.window.close(), { description = "Close window" })
hl.bind(mod .. " + SHIFT + Q", hl.dsp.window.kill(), { description = "Kill window" })
hl.bind(mod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), { description = "Fullscreen" })
hl.bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }), { description = "Maximize" })
hl.bind(mod .. " + SHIFT + Space", float_centred, { description = "Toggle centered float" })
hl.bind(mod .. " + P", hl.dsp.window.pseudo(), { description = "Toggle pseudo-tiling" })
hl.bind(mod .. " + J", flip_split, { description = "Flip split direction" })
hl.bind(mod .. " + SHIFT + L", hl.dsp.global("quickshell:layout"), { description = "Cycle layout" })

hl.bind(mod .. " + left", hl.dsp.focus({ direction = "l" }))
hl.bind(mod .. " + right", hl.dsp.focus({ direction = "r" }))
hl.bind(mod .. " + up", hl.dsp.focus({ direction = "u" }))
hl.bind(mod .. " + down", hl.dsp.focus({ direction = "d" }))
hl.bind("ALT + Tab", hl.dsp.window.cycle_next(), { repeating = true })
hl.bind("ALT + SHIFT + Tab", hl.dsp.window.cycle_next({ next = false }), { repeating = true })

hl.bind(mod .. " + SHIFT + left", hl.dsp.window.move({ direction = "l" }))
hl.bind(mod .. " + SHIFT + right", hl.dsp.window.move({ direction = "r" }))
hl.bind(mod .. " + SHIFT + up", hl.dsp.window.move({ direction = "u" }))
hl.bind(mod .. " + SHIFT + down", hl.dsp.window.move({ direction = "d" }))

hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Workspaces (re-pressing active workspace toggles back)
local before = {}
local showing = {}

for _, monitor in ipairs(hl.get_monitors() or {}) do
    if monitor.active_workspace then
        showing[monitor.name] = monitor.active_workspace.id
    end
end

hl.on("workspace.active", function(workspace)
    local monitor = workspace and workspace.monitor
    if not monitor then
        return
    end
    local name = monitor.name
    if showing[name] ~= nil and showing[name] ~= workspace.id then
        before[name] = showing[name]
    end
    showing[name] = workspace.id
end)

for i = 1, 5 do
    hl.bind(mod .. " + " .. i, function()
        local monitor = hl.get_active_monitor()
        local active = hl.get_active_workspace()
        local back = monitor and before[monitor.name]
        local target = (active and active.id == i and back and back ~= i) and back or i
        hl.dispatch(hl.dsp.focus({ workspace = target, on_current_monitor = true }))
    end)
    hl.bind(mod .. " + ALT + " .. i, hl.dsp.window.move({ workspace = i }))
end

hl.bind(mod .. " + TAB", hl.dsp.focus({ workspace = "previous" }))
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "m+1" }))
hl.bind(mod .. " + mouse_up", hl.dsp.focus({ workspace = "m-1" }))

-- Scratchpad
local scratchpad = "special:scratchpad"
hl.bind(mod .. " + Z", hl.dsp.workspace.toggle_special("scratchpad"))
hl.bind(mod .. " + SHIFT + Z", function()
    local window = hl.get_active_window()
    if not window then
        return
    end
    if window.workspace and window.workspace.name == scratchpad then
        local monitor = hl.get_active_monitor()
        if monitor and monitor.active_workspace then
            hl.dispatch(hl.dsp.window.move({ workspace = monitor.active_workspace.id }))
        end
        return
    end
    hl.dispatch(hl.dsp.window.move({ workspace = scratchpad, follow = false }))
end)

-- Screens
hl.bind(mod .. " + CTRL + left", hl.dsp.focus({ monitor = "l" }))
hl.bind(mod .. " + CTRL + right", hl.dsp.focus({ monitor = "r" }))
hl.bind(mod .. " + ALT + left", hl.dsp.window.move({ monitor = "l" }))
hl.bind(mod .. " + ALT + right", hl.dsp.window.move({ monitor = "r" }))

-- Media and hardware keys
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86Launch6", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.global("quickshell:brightnessUp"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.global("quickshell:brightnessDown"), { locked = true, repeating = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

-- Session, shell, and utilities
hl.bind(mod .. " + Space", hl.dsp.global("quickshell:launcher"), { description = "Toggle launcher" })
hl.bind(mod .. " + V", hl.dsp.global("quickshell:clipboard"), { description = "Toggle clipboard history" })
hl.bind(mod .. " + W", hl.dsp.global("quickshell:wallpapers"), { description = "Toggle wallpaper picker" })
hl.bind(mod .. " + SHIFT + S", hl.dsp.global("quickshell:capture"), { description = "Open screenshot overlay" })
hl.bind("Print", hl.dsp.global("quickshell:capture"), { description = "Open screenshot overlay" })
hl.bind(mod .. " + SHIFT + C", hl.dsp.global("quickshell:picker"), { description = "Pick color" })
hl.bind(mod .. " + X", hl.dsp.global("quickshell:session"), { description = "Toggle session menu" })
hl.bind("CTRL + ALT + Delete", hl.dsp.global("quickshell:session"))
hl.bind("XF86PowerOff", hl.dsp.global("quickshell:session"))
hl.bind(mod .. " + L", hl.dsp.global("quickshell:lock"), { description = "Lock screen" })
hl.bind(mod .. " + CTRL + B", hl.dsp.global("quickshell:zen"), { description = "Toggle bar" })
hl.bind(mod .. " + SHIFT + D", hl.dsp.dpms(), { locked = true, description = "Toggle display power" })
hl.bind(mod .. " + CTRL + R", hl.dsp.exec_cmd("sh -c 'pkill -x qs 2>/dev/null || true; sleep 0.3; for p in $(ps -eo pid=,cmd= | awk \"/wl-paste --watch echo changed$/ {print \\$1}\"); do kill \"$p\" 2>/dev/null || true; done; exec qs -d'"), { description = "Restart shell" })

-- Laptop lid
hl.bind("switch:on:Lid Switch", hl.dsp.global("quickshell:lidClosed"), { locked = true })
