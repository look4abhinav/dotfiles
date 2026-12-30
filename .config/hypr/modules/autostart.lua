-- Autostart
--
-- Quickshell owns org.freedesktop.Notifications, clipboard watching, idle
-- locking, and polkit auth (falling back to the KDE agent if needed).

local apps = require("modules.programs")

local programs = {
    "qs -d",
    "awww-daemon",
    "hyprctl setcursor Bibata-Modern-Ice 26",
    "kanshi",
}

hl.on("hyprland.start", function()
    for _, cmd in ipairs(programs) do
        hl.exec_cmd(cmd)
    end

    -- Only reload hyprpm when plugins are already built so login stays quiet.
    hl.exec_cmd(
        's="${XDG_STATE_HOME:-$HOME/.local/state}/impasto"; '
            .. 'if test -f "$s/plugins-pending"; then r=$(cat "$s/plugins-pending"); '
            .. 'elif test -d "/var/cache/hyprpm/$USER" && { hyprpm reload; '
            .. 'hyprctl plugin list | grep -q "^no plugins loaded" && hyprpm list | grep -q true; }; then '
            .. 'r=$(sed -n 3p "$s/version"); else exit 0; fi; '
            .. 'test -x "$r/setup" && '
            .. apps.terminal
            .. ' --wait-after-command=true -e "$r/setup" plugins'
    )
end)
