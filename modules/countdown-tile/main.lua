-- Countdown: days until (or since) a chosen date. Edit mode shows the title and date inputs.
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

-- Interface language from HyprDroid (ui.language, part of ui.tile); English is the default.
local EN = {
    title = "Countdown",
    noDate = "Date unavailable",
    newYear = "New Year",
    today = "Today",
    ago = " ago",
    untilDate = "until ",
    sinceDate = "since ",
    edit = "Edit",
    format = "Use YYYY-MM-DD",
}
local RU = {
    title = "Отсчёт",
    noDate = "Дата недоступна",
    newYear = "Новый год",
    today = "Сегодня",
    ago = " назад",
    untilDate = "до ",
    sinceDate = "с ",
    edit = "Изменить",
    format = "Формат ГГГГ-ММ-ДД",
}
local function T()
    return system.get("ui.language") == "ru" and RU or EN
end

local MAX_TITLE = 32

-- English: 1 day, 2 days. Russian: 1 день, 2 дня, 5 дней, 11 дней, 21 день.
local function days(n)
    if T() == RU then
        local last, tens = n % 10, n % 100
        if last == 1 and tens ~= 11 then return n .. " день" end
        if last >= 2 and last <= 4 and (tens < 12 or tens > 14) then return n .. " дня" end
        return n .. " дней"
    end
    return n == 1 and "1 day" or (n .. " days")
end

local ticking = false
local function render()
    local time = system.get("device.time")
    local today = time and parseDate(time.date)
    local children = {}
    if not today then
        children[1] = {type = "text", value = T().title}
        children[2] = {type = "text", value = T().noDate}
    else
        -- Default target: the next New Year's Day.
        local date = state.get("date", (fromDays(today) + 1) .. "-01-01")
        local target = parseDate(date)
        local diff = target - today
        children[#children + 1] = {type = "text", value = state.get("title", T().newYear)}
        children[#children + 1] = {type = "text", value = diff == 0 and T().today
            or (diff > 0 and days(diff) or (days(-diff) .. T().ago))}
        children[#children + 1] = {type = "text", value = (diff >= 0 and T().untilDate or T().sinceDate) .. date}
    end
    local editing = state.get("edit", false)
    children[#children + 1] = {type = "row", children = {
        {type = "text", value = T().edit},
        {type = "switch", id = "edit", value = editing},
    }}
    if editing then
        children[#children + 1] = {type = "textInput", id = "title", value = state.get("title", T().newYear)}
        local draft = state.get("draft", state.get("date", ""))
        children[#children + 1] = {type = "textInput", id = "date", value = draft}
        if draft ~= "" and not parseDate(draft) then
            children[#children + 1] = {type = "text", value = T().format}
        end
    end
    hypr.ui.render({type = "column", children = children})
    if not ticking then
        ticking = true
        timer.every("day", 60000)
    end
end

hypr.ui.on("onChange", "edit", function(event)
    state.set("edit", event.value)
    render()
end)
-- Core sends onChange after a pause in typing and onSubmit on Done; both carry the full text.
local function setTitle(event)
    if #event.value <= MAX_TITLE then state.set("title", event.value) end
    render()
end
local function setDate(event)
    if #event.value <= 10 then
        state.set("draft", event.value)
        if parseDate(event.value) then state.set("date", event.value) end
    end
    render()
end
hypr.ui.on("onChange", "title", setTitle)
hypr.ui.on("onSubmit", "title", setTitle)
hypr.ui.on("onChange", "date", setDate)
hypr.ui.on("onSubmit", "date", setDate)
hypr.ui.on("onTimer", "day", render)
hypr.ui.on("onResume", "", render)
render()
