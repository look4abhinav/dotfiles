-- Keybindings
--
-- Supports profile-overridden bindings from Quickshell's keys.tsv. Descriptions
-- act as the stable keys between Settings > Keys and this file.

local apps = require("modules.programs")
local mainMod = "SUPER"

local function profile_keys()
    local state = os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")
    local keys = {}
    local file = io.open(state .. "/quickshell/keys.tsv")
    if not file then
        return keys
    end
    for line in file:lines() do
        local description, combination = line:match("^([^#\t][^\t]*)\t(.*)$")
        if description then
            keys[description] = combination
        end
    end
    file:close()
    return keys
end

local keys = profile_keys()

local function normal(combination)
    return (combination:upper():gsub("%s", ""))
end

local taken = {}
for _, combination in pairs(keys) do
    if combination ~= "" then
        taken[normal(combination)] = true
    end
end

local function bind(combination, action, options)
    local chosen = keys[options.description]
    if chosen == nil then
        chosen = combination
        if taken[normal(chosen)] then
            chosen = ""
        end
    end
    if chosen ~= "" then
        hl.bind(chosen, action, options)
    end
end

hl.config({
    binds = {
        workspace_back_and_forth = true,
    },
})

local home = os.getenv("HOME") or ""

-- Applications
bind(mainMod .. " + Return", hl.dsp.exec_cmd(apps.terminal), { description = "Applications · Open a terminal" })
bind(mainMod .. " + E", hl.dsp.exec_cmd(apps.file_manager), { description = "Applications · Open the file manager" })
bind(mainMod .. " + B", hl.dsp.exec_cmd(apps.browser), { description = "Applications · Open the browser" })
bind(
    mainMod .. " + SHIFT + B",
    hl.dsp.exec_cmd(apps.browser .. " --private-window"),
    { description = "Applications · Open private browser window" }
)
bind(
    mainMod .. " + SHIFT + H",
    hl.dsp.exec_cmd(home .. "/.local/bin/herdr-app"),
    { description = "Applications · Open herdr" }
)
bind(
    mainMod .. " + W",
    hl.dsp.global("quickshell:wallpaperWindow"),
    { description = "Shell · Open wallpaper gallery" }
)

-- Voice to text (push-to-talk): start on press, stop on release
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(home .. "/.config/hypr/custom/hyprvoice.sh start"))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(home .. "/.config/hypr/custom/hyprvoice.sh stop"), { release = true })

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

bind(mainMod .. " + Q", hl.dsp.window.close(), { description = "Windows · Close the focused window" })
bind(mainMod .. " + SHIFT + Q", hl.dsp.window.kill(), { description = "Windows · Kill the focused window" })
bind(
    mainMod .. " + F",
    hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }),
    { description = "Windows · Full screen" }
)
bind(
    mainMod .. " + SHIFT + F",
    hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }),
    { description = "Windows · Maximise, keeping the bar" }
)
bind(mainMod .. " + SHIFT + Space", float_centred, { description = "Windows · Float or tile the window" })
bind(mainMod .. " + P", hl.dsp.window.pseudo(), { description = "Windows · Toggle pseudo-tiling" })
bind(mainMod .. " + J", flip_split, { description = "Windows · Flip the split direction" })
bind(mainMod .. " + SHIFT + L", hl.dsp.global("quickshell:layout"), { description = "Windows · Cycle the layout" })

bind(mainMod .. " + left", hl.dsp.focus({ direction = "l" }), { description = "Windows · Focus the window left" })
bind(mainMod .. " + right", hl.dsp.focus({ direction = "r" }), { description = "Windows · Focus the window right" })
bind(mainMod .. " + up", hl.dsp.focus({ direction = "u" }), { description = "Windows · Focus the window up" })
bind(mainMod .. " + down", hl.dsp.focus({ direction = "d" }), { description = "Windows · Focus the window down" })

bind("ALT + Tab", hl.dsp.window.cycle_next(), { repeating = true, description = "Windows · Next window" })
bind(
    "ALT + SHIFT + Tab",
    hl.dsp.window.cycle_next({ next = false }),
    { repeating = true, description = "Windows · Previous window" }
)

bind(
    mainMod .. " + SHIFT + left",
    hl.dsp.window.move({ direction = "l" }),
    { description = "Windows · Move the window left" }
)
bind(
    mainMod .. " + SHIFT + right",
    hl.dsp.window.move({ direction = "r" }),
    { description = "Windows · Move the window right" }
)
bind(
    mainMod .. " + SHIFT + up",
    hl.dsp.window.move({ direction = "u" }),
    { description = "Windows · Move the window up" }
)
bind(
    mainMod .. " + SHIFT + down",
    hl.dsp.window.move({ direction = "d" }),
    { description = "Windows · Move the window down" }
)

bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true, description = "Windows · Drag the window" })
bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Windows · Resize the window" })

-- Workspaces (per-monitor history so re-pressing active number toggles back)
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

local function screen_order()
    local state = os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")
    local file = io.open(state .. "/quickshell/workspaces")
    if not file then
        return nil
    end
    local lines = {}
    for line in file:lines() do
        if line ~= "" and line:sub(1, 1) ~= "#" then
            lines[#lines + 1] = line
        end
    end
    file:close()
    if lines[1] ~= "screen" then
        return nil
    end
    return { table.unpack(lines, 2) }
end

local WORKSPACES = 5

local function screen_base(monitor)
    local order = monitor and screen_order()
    for position, name in ipairs(order or {}) do
        if name == monitor.name then
            return (position - 1) * WORKSPACES
        end
    end
    return 0
end

local function to_workspace(index)
    return function()
        local monitor = hl.get_active_monitor()
        local active = hl.get_active_workspace()
        local back = monitor and before[monitor.name]
        local target = screen_base(monitor) + index
        if active and active.id == target and back and back ~= target then
            target = back
        end
        hl.dispatch(hl.dsp.focus({ workspace = target, on_current_monitor = true }))
    end
end

local function move_to_workspace(index)
    return function()
        local monitor = hl.get_active_monitor()
        hl.dispatch(hl.dsp.window.move({ workspace = screen_base(monitor) + index }))
    end
end

for i = 1, WORKSPACES do
    bind(mainMod .. " + " .. i, to_workspace(i), { description = "Workspaces · Go to workspace " .. i })
    bind(
        mainMod .. " + ALT + " .. i,
        move_to_workspace(i),
        { description = "Workspaces · Move the window to workspace " .. i }
    )
end

bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "m+1" }), { description = "Workspaces · Next workspace" })
bind(
    mainMod .. " + mouse_up",
    hl.dsp.focus({ workspace = "m-1" }),
    { description = "Workspaces · Previous workspace" }
)

local scratchpad = "special:scratchpad"

local function scratchpad_send()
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
end

bind(
    mainMod .. " + Z",
    hl.dsp.workspace.toggle_special("scratchpad"),
    { description = "Workspaces · Show or hide the scratchpad" }
)
bind(
    mainMod .. " + SHIFT + Z",
    scratchpad_send,
    { description = "Workspaces · Send the window to the scratchpad or back" }
)

-- Screens
local function trade_workspace(direction)
    return function()
        local here = hl.get_active_monitor()
        if not here then
            return
        end

        hl.dispatch(hl.dsp.focus({ monitor = direction }))

        local there = hl.get_active_monitor()
        if not there or there.name == here.name then
            return
        end

        if not screen_order() then
            hl.dispatch(hl.dsp.workspace.swap_monitors({ monitor1 = here.name, monitor2 = there.name }))
            return
        end

        local from, to = here.active_workspace, there.active_workspace
        if not from or not to then
            return
        end
        local leaving = hl.get_workspace_windows(from.id) or {}
        local arriving = hl.get_workspace_windows(to.id) or {}
        for _, window in ipairs(leaving) do
            hl.dispatch(
                hl.dsp.window.move({ workspace = to.id, window = "address:" .. window.address, follow = false })
            )
        end
        for _, window in ipairs(arriving) do
            hl.dispatch(
                hl.dsp.window.move({ workspace = from.id, window = "address:" .. window.address, follow = false })
            )
        end
    end
end

bind(mainMod .. " + CTRL + left", hl.dsp.focus({ monitor = "l" }), { description = "Screens · Focus the screen left" })
bind(
    mainMod .. " + CTRL + right",
    hl.dsp.focus({ monitor = "r" }),
    { description = "Screens · Focus the screen right" }
)
bind(
    mainMod .. " + ALT + left",
    hl.dsp.window.move({ monitor = "l" }),
    { description = "Screens · Send the window to the screen left" }
)
bind(
    mainMod .. " + ALT + right",
    hl.dsp.window.move({ monitor = "r" }),
    { description = "Screens · Send the window to the screen right" }
)
bind(
    mainMod .. " + ALT + SHIFT + left",
    trade_workspace("l"),
    { description = "Screens · Take the workspace to the screen left" }
)
bind(
    mainMod .. " + ALT + SHIFT + right",
    trade_workspace("r"),
    { description = "Screens · Take the workspace to the screen right" }
)

-- Media keys
local function volume_limit()
    local state = os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")
    local file = io.open(state .. "/quickshell/settings.json")
    if not file then
        return 1
    end
    local text = file:read("a")
    file:close()
    local most = tonumber(text:match('"volumeMax"%s*:%s*(%d+)') or "")
    return most and math.max(100, math.min(150, most)) / 100 or 1
end

local function volume_up()
    hl.dispatch(hl.dsp.exec_cmd("wpctl set-volume -l " .. volume_limit() .. " @DEFAULT_AUDIO_SINK@ 5%+"))
end

bind("XF86AudioRaiseVolume", volume_up, { locked = true, repeating = true, description = "Media · Volume up" })
bind(
    "XF86AudioLowerVolume",
    hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
    { locked = true, repeating = true, description = "Media · Volume down" }
)
bind(
    "XF86AudioMute",
    hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
    { locked = true, description = "Media · Mute output" }
)
bind(
    "XF86AudioMicMute",
    hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
    { locked = true, description = "Media · Mute microphone" }
)
bind(
    "XF86MonBrightnessUp",
    hl.dsp.global("quickshell:brightnessUp"),
    { locked = true, repeating = true, description = "Media · Brightness up" }
)
bind(
    "XF86MonBrightnessDown",
    hl.dsp.global("quickshell:brightnessDown"),
    { locked = true, repeating = true, description = "Media · Brightness down" }
)
bind(
    "XF86Launch6",
    hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
    { locked = true, description = "Media · Mute microphone (Acer)" }
)
bind(
    "Caps_Lock",
    hl.dsp.global("quickshell:capsLock"),
    { description = "Shell · Say when Caps Lock turns on or off", ignore_mods = true, non_consuming = true }
)

bind(
    "XF86AudioPlay",
    hl.dsp.exec_cmd("playerctl play-pause"),
    { locked = true, description = "Media · Play or pause" }
)
bind(
    "XF86AudioPause",
    hl.dsp.exec_cmd("playerctl play-pause"),
    { locked = true, description = "Media · Play or pause, from the pause key" }
)
bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true, description = "Media · Next track" })
bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true, description = "Media · Previous track" })

-- Session
bind(mainMod .. " + X", hl.dsp.global("quickshell:session"), { description = "Session · Session menu" })
bind(
    "CTRL + ALT + Delete",
    hl.dsp.global("quickshell:session"),
    { description = "Session · Session menu, from CTRL + ALT + Delete" }
)
bind(
    "XF86PowerOff",
    hl.dsp.global("quickshell:session"),
    { description = "Session · Session menu, from the power button" }
)
bind(mainMod .. " + L", hl.dsp.global("quickshell:lock"), { description = "Session · Lock the screen" })
bind(
    mainMod .. " + SHIFT + E",
    hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"),
    { description = "Session · Exit Hyprland" }
)

-- Utilities
bind(
    mainMod .. " + SHIFT + D",
    hl.dsp.dpms(),
    { locked = true, description = "Utilities · Turn the screen off or back on" }
)
bind(
    mainMod .. " + CTRL + R",
    hl.dsp.exec_cmd("pkill -x quickshell; pkill -x qs; sleep 0.5; qs -d"),
    { description = "Utilities · Restart the shell" }
)

-- Shell
bind(mainMod .. " + Space", hl.dsp.global("quickshell:launcher"), { description = "Shell · Open the launcher" })
bind(
    "SUPER_L",
    hl.dsp.global("quickshell:superTap"),
    { description = "Shell · Open the launcher when Super is tapped", release = true, ignore_mods = true }
)
bind("SUPER_L", hl.dsp.global("quickshell:workspaceNumber"), {
    description = "Shell · Show the workspace numbers while Super is held",
    ignore_mods = true,
    non_consuming = true,
})
bind(mainMod .. " + A", hl.dsp.global("quickshell:controls"), { description = "Shell · Open the control centre" })
bind(
    mainMod .. " + TAB",
    hl.dsp.focus({ workspace = "previous" }),
    { description = "Workspaces · Toggle the last workspace" }
)
bind(
    mainMod .. " + SHIFT + TAB",
    hl.dsp.global("quickshell:overview"),
    { description = "Shell · Open the workspace overview" }
)
bind(mainMod .. " + comma", hl.dsp.global("quickshell:settings"), { description = "Shell · Open settings" })
bind(mainMod .. " + T", hl.dsp.global("quickshell:appearance"), { description = "Shell · Open appearance" })
bind(mainMod .. " + SHIFT + T", hl.dsp.global("quickshell:palette"), { description = "Shell · Open the palette" })
bind(mainMod .. " + U", hl.dsp.global("quickshell:stats"), { description = "Shell · Open system statistics" })
bind(mainMod .. " + SHIFT + P", hl.dsp.global("quickshell:pet"), { description = "Shell · Open the pet" })
bind(mainMod .. " + G", hl.dsp.global("quickshell:games"), { description = "Shell · Open the games" })
bind(mainMod .. " + S", hl.dsp.global("quickshell:notes"), { description = "Shell · Open the notes" })
bind(mainMod .. " + K", hl.dsp.global("quickshell:board"), { description = "Shell · Open the task board" })
bind(mainMod .. " + H", hl.dsp.global("quickshell:keys"), { description = "Shell · Show every key" })
bind(
    mainMod .. " + CTRL + H",
    hl.dsp.global("quickshell:cheatsheetWindow"),
    { description = "Shell · Open the cheatsheet in a window" }
)
bind(mainMod .. " + CTRL + B", hl.dsp.global("quickshell:zen"), { description = "Shell · Hide or show the bar" })
bind(
    mainMod .. " + CTRL + W",
    hl.dsp.global("quickshell:widgets"),
    { description = "Shell · Hide or show the desktop widgets" }
)
bind("", hl.dsp.global("quickshell:osk"), { description = "Shell · Show or hide the on-screen keyboard" })
bind(mainMod .. " + SHIFT + G", hl.dsp.global("quickshell:game"), { description = "Shell · Turn game mode on or off" })
bind(mainMod .. " + I", hl.dsp.global("quickshell:packages"), { description = "Shell · Open the packages" })
bind(
    mainMod .. " + SHIFT + M",
    hl.dsp.global("quickshell:machines"),
    { description = "Shell · Open the virtual machines" }
)
bind(mainMod .. " + O", hl.dsp.global("quickshell:servers"), { description = "Shell · Open the development servers" })
bind(mainMod .. " + Y", hl.dsp.global("quickshell:screentime"), { description = "Shell · Open the screen time" })
bind(
    mainMod .. " + SHIFT + W",
    hl.dsp.global("quickshell:camera"),
    { description = "Shell · Open the camera effects" }
)
bind(mainMod .. " + V", hl.dsp.global("quickshell:clipboard"), { description = "Shell · Open the clipboard history" })
bind(mainMod .. " + period", hl.dsp.global("quickshell:emoji"), { description = "Shell · Pick an emoji" })
bind(
    mainMod .. " + SHIFT + C",
    hl.dsp.global("quickshell:picker"),
    { description = "Shell · Pick a colour off the screen" }
)
bind(
    mainMod .. " + ALT + C",
    hl.dsp.global("quickshell:themeColour"),
    { description = "Shell · Pick a theme colour off the screen" }
)
bind(
    mainMod .. " + SHIFT + S",
    hl.dsp.global("quickshell:capture"),
    { description = "Shell · Open the capture surface" }
)
bind("Print", hl.dsp.global("quickshell:capture"), { description = "Shell · Open the capture surface, from Print" })
bind(
    mainMod .. " + SHIFT + R",
    hl.dsp.global("quickshell:record"),
    { description = "Shell · Start or stop recording the screen" }
)
bind("", hl.dsp.global("quickshell:captureRegion"), { description = "Shell · Capture a region" })
bind("", hl.dsp.global("quickshell:captureWindow"), { description = "Shell · Capture a window" })
bind("", hl.dsp.global("quickshell:captureScreen"), { description = "Shell · Capture the whole screen" })
bind("", hl.dsp.global("quickshell:captureEdit"), { description = "Shell · Capture a region and annotate it" })
bind("", hl.dsp.global("quickshell:captureText"), { description = "Shell · Read a region as text" })
bind("", hl.dsp.global("quickshell:widgetsEdit"), { description = "Shell · Arrange the desktop widgets" })
bind("", hl.dsp.global("quickshell:media"), { description = "Shell · Open the media panel" })
bind("", hl.dsp.global("quickshell:connectivity"), { description = "Shell · Open Wi-Fi, Bluetooth and Sound" })
bind("", hl.dsp.global("quickshell:dismissNotification"), { description = "Shell · Dismiss the notification" })

-- Scratchpads
do
    local function start_line(command)
        local quoted = "'" .. command:gsub("'", "'\\''") .. "'"
        return 'sh -c \'if command -v uwsm-app >/dev/null; then exec uwsm-app -- sh -c "$1"; '
            .. 'else exec sh -c "$1"; fi\' _ '
            .. quoted
    end

    local function toggle_scratchpad(name, command)
        local workspace = hl.get_workspace("special:" .. name)
        if command ~= "" and (workspace == nil or workspace.windows == 0) then
            hl.dispatch(hl.dsp.exec_cmd(start_line(command), { workspace = "special:" .. name }))
        end
        hl.dispatch(hl.dsp.workspace.toggle_special(name))
    end

    local state = os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")
    local file = io.open(state .. "/quickshell/scratchpads.tsv")
    if file then
        for line in file:lines() do
            local name, combination, label, command = line:match("^([^#\t][^\t]*)\t([^\t]*)\t([^\t]*)\t?(.*)$")
            if name and combination ~= "" then
                hl.unbind(combination)
                hl.bind(combination, function()
                    toggle_scratchpad(name, command)
                end, { description = "Workspaces · Scratchpad " .. (label ~= "" and label or name) })
            end
        end
        file:close()
    end
end

-- Laptop lid
hl.bind(
    "switch:on:Lid Switch",
    hl.dsp.global("quickshell:lidClosed"),
    { locked = true, description = "Session · The laptop lid was closed" }
)
hl.bind(
    "switch:off:Lid Switch",
    hl.dsp.global("quickshell:lidOpened"),
    { locked = true, description = "Session · The laptop lid was opened" }
)
