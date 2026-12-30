-- Environment variables exported to the Hyprland session.

local vars = {
    { "XCURSOR_SIZE", "26" },
    { "HYPRCURSOR_SIZE", "26" },
    { "HYPRCURSOR_THEME", "impasto-cursor" },
    { "XCURSOR_THEME", "Bibata-Modern-Ice" },
    { "QT_QPA_PLATFORM", "wayland;xcb" },
    { "QT_QPA_PLATFORMTHEME", "qt6ct" },
    { "QT_WAYLAND_DISABLE_WINDOWDECORATION", "1" },
    { "QT_AUTO_SCREEN_SCALE_FACTOR", "1" },
}

local runtime = os.getenv("XDG_RUNTIME_DIR")
if runtime ~= nil and runtime ~= "" then
    hl.env("SSH_AUTH_SOCK", runtime .. "/ssh-agent.socket")
end

for _, v in ipairs(vars) do
    hl.env(v[1], v[2])
end

local home = os.getenv("HOME")
local config = os.getenv("XDG_CONFIG_HOME") or home .. "/.config"

local function user_dirs()
    local dirs = {}
    local file = io.open(config .. "/user-dirs.dirs")
    if not file then
        return dirs
    end
    for line in file:lines() do
        local name, value = line:match('^XDG_(%u+)_DIR="(.*)"$')
        if name then
            local rest = value:match("^%$HOME(.*)$")
            dirs[name] = (rest and home .. rest or value):gsub("\\(.)", "%1")
        end
    end
    file:close()
    return dirs
end

local dirs = user_dirs()
local captures = dirs.SCREENSHOTS or (dirs.PICTURES or home) .. "/Screenshots"
local recordings = dirs.SCREENCASTS or (dirs.VIDEOS or home) .. "/Screencasts"
local camera = dirs.CAMERA or (dirs.PICTURES or home) .. "/Camera"

hl.env("IMPASTO_CAPTURES", captures)
hl.env("HYPRSHOT_DIR", captures)
hl.env("IMPASTO_RECORDINGS", recordings)
hl.env("IMPASTO_CAMERA", camera)
