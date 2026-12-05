-- World clock: up to three places with a fixed UTC offset each (30-minute steps). Daylight saving
-- is not applied, because the sandbox gets only the device's own offset (device.time.utcOffset).
-- Interface language from HyprDroid (ui.language, part of ui.tile); English is the default.
local EN = {
    title = "World clock", noTime = "Time unavailable", update = "Update HyprDroid for world time",
    edit = "Edit", place = "Place ", earlier = "−30 min", later = "+30 min",
    names = {"London", "New York", "Tokyo"},
}
local RU = {
    title = "Мировое время", noTime = "Время недоступно", update = "Обновите HyprDroid для мирового времени",
    edit = "Изменить", place = "Место ", earlier = "−30 мин", later = "+30 мин",
    names = {"Лондон", "Нью-Йорк", "Токио"},
}
local function T()
    return system.get("ui.language") == "ru" and RU or EN
end

local function pad(n)
    return n < 10 and ("0" .. n) or ("" .. n)
end
local function timeText(s)
    return pad(s // 3600) .. ":" .. pad(s // 60 % 60) .. ":" .. pad(s % 60)
end
local function parseTime(text)
    if not text or #text ~= 8 then return nil end
    local lo, hi = 0, 86399
    while lo < hi do
        local mid = (lo + hi) // 2
        if timeText(mid) < text then lo = mid + 1 else hi = mid end
    end
    if timeText(lo) == text then return lo end
    return nil
end

local PLACES = 3
local DEFAULT_OFFSETS = {0, -300, 540}

local function int(n)
    return (n // 1) | 0
end

local function offsetText(minutes)
    local sign = minutes < 0 and "−" or "+"
    local m = minutes < 0 and -minutes or minutes
    return "UTC" .. sign .. (m // 60) .. (m % 60 ~= 0 and (":" .. pad(m % 60)) or "")
end

local function render()
    local t = system.get("device.time")
    local local_seconds = t and parseTime(t.time24)
    local children = {{type = "row", children = {{type = "icon", glyph = "CLOCK"}, {type = "text", value = T().title}}}}
    if not local_seconds then
        children[#children + 1] = {type = "text", value = T().noTime}
    elseif t.utcOffset == nil then
        children[#children + 1] = {type = "text", value = T().update}
    else
        local utc = local_seconds - t.utcOffset * 60
        for i = 1, PLACES do
            local offset = int(state.get("o" .. i, DEFAULT_OFFSETS[i]))
            local at = utc + offset * 60
            at = at % 86400
            -- Day relative to the device's own date.
            local localDay = (utc + t.utcOffset * 60) // 86400
            local shift = (utc + offset * 60) // 86400 - localDay
            local mark = shift > 0 and "  +1" or (shift < 0 and "  −1" or "")
            children[#children + 1] = {type = "row", children = {
                {type = "text", value = state.get("n" .. i, T().names[i])},
                {type = "text", value = pad(at // 3600) .. ":" .. pad(at // 60 % 60) .. mark},
            }}
        end
    end
    local editing = state.get("edit", false)
    children[#children + 1] = {type = "row", children = {
        {type = "text", value = T().edit},
        {type = "switch", id = "edit", value = editing},
    }}
    if editing then
        local sel = int(state.get("sel", 1))
        children[#children + 1] = {type = "row", children = {
            {type = "button", id = "p1", text = "1"}, {type = "button", id = "p2", text = "2"}, {type = "button", id = "p3", text = "3"},
        }}
        children[#children + 1] = {type = "text", value = T().place .. sel .. " · " .. offsetText(int(state.get("o" .. sel, DEFAULT_OFFSETS[sel])))}
        children[#children + 1] = {type = "textInput", id = "name", value = state.get("n" .. sel, T().names[sel])}
        children[#children + 1] = {type = "row", children = {
            {type = "button", id = "earlier", text = T().earlier}, {type = "button", id = "later", text = T().later},
        }}
    end
    hypr.ui.render({type = "column", children = children})
end

local ticking = false
local function tick()
    if not ticking then
        ticking = true
        timer.every("minute", 30000)
    end
end

local function shift(delta)
    local sel = int(state.get("sel", 1))
    local value = int(state.get("o" .. sel, DEFAULT_OFFSETS[sel])) + delta
    if value >= -720 and value <= 840 then state.set("o" .. sel, value) end
    render()
end

-- Core sends onChange after a pause in typing and onSubmit on Done; both carry the full text.
local function rename(event)
    if #event.value <= 32 then state.set("n" .. int(state.get("sel", 1)), event.value) end
    render()
end

for i = 1, PLACES do
    hypr.ui.on("onClick", "p" .. i, function() state.set("sel", i); render() end)
end
hypr.ui.on("onClick", "earlier", function() shift(-30) end)
hypr.ui.on("onClick", "later", function() shift(30) end)
hypr.ui.on("onChange", "name", rename)
hypr.ui.on("onSubmit", "name", rename)
hypr.ui.on("onChange", "edit", function(event) state.set("edit", event.value); render() end)
hypr.ui.on("onTimer", "minute", render)
hypr.ui.on("onResume", "", render)
tick()
render()
