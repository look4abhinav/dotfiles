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
