-- Stopwatch: start, pause, laps and reset. The start time is stored rather than counted,
-- because Core pauses timers while the tile is hidden. One-second resolution (device.time).
-- Interface language from HyprDroid (ui.language, part of ui.tile); English is the default.
local EN = {
    title = "Stopwatch",
    noTime = "Time unavailable",
    start = "Start",
    pause = "Pause",
    lap = "Lap",
    reset = "Reset",
    lapN = "Lap ",
}
local RU = {
    title = "Секундомер",
    noTime = "Время недоступно",
    start = "Старт",
    pause = "Пауза",
    lap = "Круг",
    reset = "Сброс",
    lapN = "Круг ",
}
local function T()
    return system.get("ui.language") == "ru" and RU or EN
end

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

local MAX_LAPS = 3

local function int(n)
    return (n // 1) | 0
end

local function now()
    local t = system.get("device.time")
    local day = t and parseDate(t.date)
    local second = t and parseTime(t.time24)
    if not (day and second) then return nil end
    return day * 86400 + second
end

local function duration(s)
    s = int(s)
    local h, m = s // 3600, s // 60 % 60
    return (h > 0 and (h .. ":" .. pad(m)) or pad(m)) .. ":" .. pad(s % 60)
end

local function elapsed(current)
    local base = int(state.get("base", 0))
    if state.get("running", false) then
        local since = current - int(state.get("startAt", current))
        if since < 0 then since = 0 end
        return base + since
    end
    return base
end

local ticking = false
local function render()
    local current = now()
    if not current then
        hypr.ui.render({type = "column", children = {
            {type = "text", value = T().title},
            {type = "text", value = T().noTime},
        }})
        return
    end
    local running = state.get("running", false)
    local children = {
        {type = "row", children = {
            {type = "icon", glyph = "CLOCK"},
            {type = "text", value = T().title},
        }},
        {type = "text", value = duration(elapsed(current))},
        {type = "row", children = {
            {type = "button", id = "toggle", text = running and T().pause or T().start},
            {type = "button", id = "lap", text = T().lap},
            {type = "button", id = "reset", text = T().reset},
        }},
    }
    local laps = int(state.get("laps", 0))
    for i = laps, 1, -1 do
        if i > laps - MAX_LAPS then
            children[#children + 1] = {type = "text", value = T().lapN .. i .. "  " .. duration(state.get("lap" .. ((i - 1) % MAX_LAPS + 1), 0))}
        end
    end
    hypr.ui.render({type = "column", children = children})
    if running and not ticking then
        ticking = true
        timer.every("tick", 1000)
    end
end

hypr.ui.on("onClick", "toggle", function()
    local current = now()
    if current then
        if state.get("running", false) then
            state.set("base", elapsed(current))
            state.set("running", false)
        else
            state.set("startAt", current)
            state.set("running", true)
        end
    end
    render()
end)

hypr.ui.on("onClick", "lap", function()
    local current = now()
    if current then
        local laps = int(state.get("laps", 0)) + 1
        state.set("laps", laps)
        state.set("lap" .. ((laps - 1) % MAX_LAPS + 1), elapsed(current))
    end
    render()
end)

hypr.ui.on("onClick", "reset", function()
    state.set("running", false)
    state.set("base", 0)
    state.set("laps", 0)
    render()
end)

hypr.ui.on("onTimer", "tick", render)
hypr.ui.on("onResume", "", render)
render()
