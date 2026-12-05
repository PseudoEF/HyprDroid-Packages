-- Weather: the current observation for the place chosen in HyprDroid Settings → Weather.
-- HyprDroid fetches it from Open-Meteo; this module has no network access and only reads weather.now.
-- Interface language from HyprDroid (ui.language, part of ui.tile); English is the default.
local EN = {
    title = "Weather", unset = "Choose a place: Settings → Weather", updated = "Updated ",
    clear = "Clear", cloudy = "Partly cloudy", overcast = "Overcast", fog = "Fog", drizzle = "Drizzle",
    rain = "Rain", snow = "Snow", showers = "Showers", snowShowers = "Snow showers", storm = "Thunderstorm",
}
local RU = {
    title = "Погода", unset = "Выберите место: Настройки → Погода", updated = "Обновлено ",
    clear = "Ясно", cloudy = "Переменная облачность", overcast = "Пасмурно", fog = "Туман", drizzle = "Морось",
    rain = "Дождь", snow = "Снег", showers = "Ливень", snowShowers = "Снегопад", storm = "Гроза",
}
local function T()
    return system.get("ui.language") == "ru" and RU or EN
end

-- WMO weather interpretation codes, as Open-Meteo reports them.
local function condition(code)
    local t = T()
    if code == 0 then return t.clear end
    if code <= 2 then return t.cloudy end
    if code == 3 then return t.overcast end
    if code == 45 or code == 48 then return t.fog end
    if code >= 51 and code <= 57 then return t.drizzle end
    if code >= 61 and code <= 67 then return t.rain end
    if code >= 71 and code <= 77 then return t.snow end
    if code >= 80 and code <= 82 then return t.showers end
    if code == 85 or code == 86 then return t.snowShowers end
    if code >= 95 then return t.storm end
    return ""
end

local function degrees(temp)
    local rounded = ((temp + 0.5) // 1) | 0
    return (rounded < 0 and ("−" .. -rounded) or ("" .. rounded)) .. "°"
end

local ticking = false
local function render()
    local now = system.get("weather.now")
    local children = {{type = "row", children = {{type = "icon", glyph = "INFO"}, {type = "text", value = T().title}}}}
    if now then
        children[#children + 1] = {type = "text", value = now.place}
        children[#children + 1] = {type = "text", value = degrees(now.temp)}
        children[#children + 1] = {type = "text", value = condition(now.code)}
        children[#children + 1] = {type = "text", value = T().updated .. now.updated}
    else
        children[#children + 1] = {type = "text", value = T().unset}
    end
    hypr.ui.render({type = "column", children = children})
    if not ticking then
        ticking = true
        timer.every("refresh", 60000)
    end
end

hypr.ui.on("onTimer", "refresh", render)
hypr.ui.on("onResume", "", render)
render()
