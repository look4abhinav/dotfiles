-- Hyprland Lua configuration. Entry point loads modules in order; each module
-- can be extended via untracked ~/.config/hypr/custom/<module>.lua.

local function load(name)
    require("modules." .. name)
    if package.searchpath("custom." .. name, package.path) then
        require("custom." .. name)
    end
end

load("monitors")
load("env")
load("autostart")
load("look")
load("animations")
load("input")
load("rules")
load("binds")

-- HyprMod managed settings
require("hyprland-gui")
