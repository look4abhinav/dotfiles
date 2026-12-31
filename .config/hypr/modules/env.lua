local vars = {
    { "XCURSOR_SIZE", "24" },
    { "HYPRCURSOR_SIZE", "24" },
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
