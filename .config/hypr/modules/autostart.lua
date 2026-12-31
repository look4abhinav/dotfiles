local programs = {
    "qs -d",
    "awww-daemon",
    "hyprctl setcursor Bibata-Modern-Ice 24",
    "kanshi",
}

hl.on("hyprland.start", function()
    for _, cmd in ipairs(programs) do
        hl.exec_cmd(cmd)
    end
end)
