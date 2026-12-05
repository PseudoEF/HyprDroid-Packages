-- Interface language from HyprDroid (ui.language, part of ui.tile); English is the default.
local EN = {
    title = "Battery",
    noLevel = "Level unavailable",
    noStatus = "Charging status unavailable",
    charging = "Charging",
    notCharging = "Not charging",
    refresh = "Refresh",
}
local RU = {
    title = "Батарея",
    noLevel = "Уровень недоступен",
    noStatus = "Статус зарядки недоступен",
    charging = "Заряжается",
    notCharging = "Не заряжается",
    refresh = "Обновить",
}
local function T()
    return system.get("ui.language") == "ru" and RU or EN
end

local function render()
    local level = system.get("battery.level")
    local charging = system.get("battery.charging")
    local children = {
        {type = "text", value = T().title},
        {type = "text", value = level and (level .. "%") or T().noLevel},
        {type = "text", value = charging == nil and T().noStatus
            or (charging and T().charging or T().notCharging)}
    }
    if level ~= nil then
        children[4] = {type = "progress", value = level / 100}
    end
    children[#children + 1] = {type = "button", id = "refresh", text = T().refresh}
    hypr.ui.render({type = "column", children = children})
end

hypr.ui.on("onClick", "refresh", render)
render()
