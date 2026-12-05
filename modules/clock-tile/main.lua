-- Interface language from HyprDroid (ui.language, part of ui.tile); English is the default.
local EN = {
    title = "Clock",
    noDate = "Date unavailable",
    noTime = "Time unavailable",
    h24 = "24-hour",
}
local RU = {
    title = "Часы",
    noDate = "Дата недоступна",
    noTime = "Время недоступно",
    h24 = "24 часа",
}
local function T()
    return system.get("ui.language") == "ru" and RU or EN
end

local function render()
    local format24 = state.get("format24", true)
    local time = system.get("device.time")
    hypr.ui.render({
        type = "column",
        children = {
            {type = "text", value = T().title},
            {type = "text", value = time and time.date or T().noDate},
            {type = "text", value = time and
                (format24 and time.time24 or time.time12) or T().noTime},
            {type = "row", children = {
                {type = "text", value = T().h24},
                {type = "switch", id = "format24", value = format24}
            }}
        }
    })
end

hypr.ui.on("onChange", "format24", function(event)
    state.set("format24", event.value)
    render()
end)
hypr.ui.on("onTimer", "clock", render)
timer.every("clock", 1000)
render()
