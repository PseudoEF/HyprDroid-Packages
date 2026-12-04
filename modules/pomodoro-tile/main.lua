-- Pomodoro: 25/5 or 50/10 focus cycles. The end time is stored rather than counted,
-- because Core pauses timers while the tile is hidden.

-- Interface language from HyprDroid (ui.language, part of ui.tile); English is the default.
local EN = {
    title = "Pomodoro",
    noTime = "Time unavailable",
    focus = "Focus",
    rest = "Break",
    pause = "Pause",
    start = "Start",
    reset = "Reset",
    sessions = "Sessions today: ",
    long = "Long cycle 50/10",
}
local RU = {
    title = "Помидор",
    noTime = "Время недоступно",
    focus = "Фокус",
    rest = "Перерыв",
    pause = "Пауза",
    start = "Старт",
    reset = "Сброс",
    sessions = "Сессий сегодня: ",
    long = "Длинный цикл 50/10",
}
local function T()
    return system.get("ui.language") == "ru" and RU or EN
end

-- Calendar helpers without the Lua standard library (the v2 sandbox exposes none).
-- "YYYY-MM-DD" and "HH:MM:SS" sort like the values they encode, so parsing is a
-- binary search over formatted candidates.
local function civil(y, m, d)
    y = m <= 2 and y - 1 or y
    local era = (y >= 0 and y or y - 399) // 400
    local yoe = y - era * 400
    local doy = (153 * (m + (m > 2 and -3 or 9)) + 2) // 5 + d - 1
    return era * 146097 + yoe * 365 + yoe // 4 - yoe // 100 + doy - 719468
end

local function pad(n)
    return n < 10 and ("0" .. n) or ("" .. n)
end

local function fromDays(days)
    local z = days + 719468
    local era = (z >= 0 and z or z - 146096) // 146097
    local doe = z - era * 146097
    local yoe = (doe - doe // 1460 + doe // 36524 - doe // 146096) // 365
    local doy = doe - (365 * yoe + yoe // 4 - yoe // 100)
    local mp = (5 * doy + 2) // 153
    local d = doy - (153 * mp + 2) // 5 + 1
    local m = mp < 10 and mp + 3 or mp - 9
    return yoe + era * 400 + (m <= 2 and 1 or 0), m, d
end

local function dateText(days)
    local y, m, d = fromDays(days)
    return y .. "-" .. pad(m) .. "-" .. pad(d)
end

local FIRST_DAY, LAST_DAY = civil(1900, 1, 1), civil(2199, 12, 31)

-- Day number of a valid ISO date, or nil.
local function parseDate(text)
    if not text or #text ~= 10 then return nil end
    local lo, hi = FIRST_DAY, LAST_DAY
    while lo < hi do
        local mid = (lo + hi) // 2
        if dateText(mid) < text then lo = mid + 1 else hi = mid end
    end
    if dateText(lo) == text then return lo end
    return nil
end

local function timeText(s)
    return pad(s // 3600) .. ":" .. pad(s // 60 % 60) .. ":" .. pad(s % 60)
end

-- Seconds since midnight of "HH:MM:SS", or nil.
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

-- State numbers come back from Core as floats; display integers without ".0".
local function int(n)
    return (n // 1) | 0
end

local function now()
    local t = system.get("device.time")
    local day = t and parseDate(t.date)
    local second = t and parseTime(t.time24)
    if not (day and second) then return nil end
    return day * 86400 + second, t.date
end

local function length(phase)
    local long = state.get("long", false)
    if phase == "break" then return (long and 10 or 5) * 60 end
    return (long and 50 or 25) * 60
end

-- render() runs once for the entrypoint and again for the delivered event; a timer may be declared once.
local ticking = false
local function tick()
    if not ticking then
        ticking = true
        timer.every("tick", 1000)
    end
end

local function render()
    local current, date = now()
    if not current then
        hypr.ui.render({type = "column", children = {
            {type = "text", value = T().title},
            {type = "text", value = T().noTime},
        }})
        return
    end
    if state.get("day", "") ~= date then
        state.set("day", date)
        state.set("done", 0)
    end
    local phase = state.get("phase", "focus")
    local running = state.get("running", false)
    local left = int(state.get("left", length(phase)))
    if running then
        left = int(state.get("endAt", current) - current)
        if left <= 0 then
            if phase == "focus" then state.set("done", int(state.get("done", 0)) + 1) end
            phase = phase == "focus" and "break" or "focus"
            running = false
            left = length(phase)
            state.set("phase", phase)
            state.set("running", false)
            state.set("left", left)
        end
    end
    hypr.ui.render({type = "column", children = {
        {type = "row", children = {
            {type = "icon", glyph = "CLOCK"},
            {type = "text", value = T().title .. " · " .. (phase == "focus" and T().focus or T().rest)},
        }},
        {type = "text", value = pad(left // 60) .. ":" .. pad(left % 60)},
        {type = "progress", value = 1 - left / length(phase)},
        {type = "row", children = {
            {type = "button", id = "toggle", text = running and T().pause or T().start},
            {type = "button", id = "reset", text = T().reset},
        }},
        {type = "text", value = T().sessions .. int(state.get("done", 0))},
        {type = "row", children = {
            {type = "text", value = T().long},
            {type = "switch", id = "long", value = state.get("long", false)},
        }},
    }})
    if running then tick() end
end

hypr.ui.on("onClick", "toggle", function()
    local current = now()
    if current then
        if state.get("running", false) then
            local left = int(state.get("endAt", current) - current)
            state.set("left", left > 0 and left or 0)
            state.set("running", false)
        else
            state.set("endAt", current + int(state.get("left", length(state.get("phase", "focus")))))
            state.set("running", true)
        end
    end
    render()
end)

hypr.ui.on("onClick", "reset", function()
    state.set("phase", "focus")
    state.set("running", false)
    state.set("left", length("focus"))
    render()
end)

hypr.ui.on("onChange", "long", function(event)
    state.set("long", event.value)
    if not state.get("running", false) then
        state.set("left", length(state.get("phase", "focus")))
    end
    render()
end)

hypr.ui.on("onTimer", "tick", render)
hypr.ui.on("onResume", "", render)
render()
