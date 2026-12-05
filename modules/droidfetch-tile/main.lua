-- DroidFetch: a neofetch-style card from the read-only system.device summary and battery.
-- Plugin API v2 sandbox: no standard library, so formatting uses only `..` and integer math.
-- Interface language from HyprDroid (ui.language, part of ui.tile); English is the default.
local EN = {
    unavailable = "unavailable",
    charging = " · charging",
    refresh = "Refresh",
}
local RU = {
    unavailable = "недоступно",
    charging = " · заряжается",
    refresh = "Обновить",
}
local function T()
    return system.get("ui.language") == "ru" and RU or EN
end

local function uptime(seconds)
    local minutes = seconds // 60
    local days, hours, mins = minutes // 1440, minutes // 60 % 24, minutes % 60
    return (days > 0 and (days .. "d ") or "") .. hours .. "h " .. mins .. "m"
end

local function render()
    local device = system.get("device.info")
    local level = system.get("battery.level")
    local charging = system.get("battery.charging")
    local children = {{type = "text", value = "user@hyprdroid"}, {type = "divider"}}
    local function field(name, value)
        children[#children + 1] = {type = "row", children = {
            {type = "text", value = name},
            {type = "text", value = value},
        }}
    end
    if device then
        field("OS", "Android " .. device.android .. " (API " .. device.sdk .. ")")
        field("Device", device.model)
        field("Uptime", uptime(device.uptime))
    else
        field("Device", T().unavailable)
    end
    field("Shell", "HyprDroid")
    if level ~= nil then
        field("Battery", level .. "%" .. (charging and T().charging or ""))
        children[#children + 1] = {type = "progress", value = level / 100}
    end
    children[#children + 1] = {type = "button", id = "refresh", text = T().refresh}
    hypr.ui.render({type = "column", children = children})
end

hypr.ui.on("onClick", "refresh", render)
hypr.ui.on("onResume", "", render)
render()
