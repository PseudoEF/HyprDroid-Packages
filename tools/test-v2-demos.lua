-- Run with Lua 5.4 from the Packages root. These mocks test module contracts, not Android isolation.
local function fixture(module, values, floats)
    local snapshot, stateValues, events, timers
    stateValues, events, timers = {}, {}, {}
    local env = {
        state = {
            get = function(key, default)
                if stateValues[key] == nil then return default end
                return stateValues[key]
            end,
            -- Core stores numbers as doubles, so a reloaded 3 comes back as 3.0.
            set = function(key, value)
                if floats and math.type(value) == "integer" then value = value + 0.0 end
                stateValues[key] = value
            end,
        },
        system = {get = function(key) return values[key] end},
        timer = {every = function(id, interval) timers[id] = interval end},
        media = {control = function(action) timers["@media"] = action end},
        hypr = {ui = {
            render = function(tree) snapshot = tree end,
            on = function(kind, id, fn) events[kind .. ":" .. id] = fn end,
        }},
    }
    assert(loadfile("modules/" .. module .. "/main.lua", "t", env))()
    return function() return snapshot end, events, timers
end

local time = {["device.time"] = {date = "2026-11-23", time24 = "15:24:00", time12 = "3:24:00 PM"}}
local clock, clockEvents, timers = fixture("clock-tile", time)
assert(clock().children[2].value == "2026-11-23")
assert(clock().children[3].value == "15:24:00")
assert(timers.clock == 1000)
clockEvents["onChange:format24"]({value = false})
assert(clock().children[3].value == "3:24:00 PM")
time["device.time"].time12 = "3:24:01 PM"
clockEvents["onTimer:clock"]()
assert(clock().children[3].value == "3:24:01 PM")

local stats = {["battery.level"] = 64, ["battery.charging"] = false}
local battery, batteryEvents = fixture("battery-tile", stats)
assert(battery().children[2].value == "64%")
assert(battery().children[3].value == "Not charging")
assert(battery().children[4].value == 0.64)
stats["battery.level"], stats["battery.charging"] = nil, true
batteryEvents["onClick:refresh"]()
assert(battery().children[2].value == "Level unavailable")
assert(battery().children[3].value == "Charging")
assert(battery().children[4].id == "refresh")

local function texts(node, out)
    out = out or {}
    if node.value ~= nil and node.type == "text" then out[#out + 1] = node.value end
    for _, child in ipairs(node.children or {}) do texts(child, out) end
    return out
end
local function shows(tree, value)
    for _, text in ipairs(texts(tree)) do if text == value then return true end end
    return false
end

local clockNow = {["device.time"] = {date = "2026-12-03", time24 = "10:00:00", time12 = "10:00:00 AM"}}
local pomodoro, pomodoroEvents, pomodoroTimers = fixture("pomodoro-tile", clockNow, true)
assert(shows(pomodoro(), "25:00") and pomodoroTimers.tick == nil)
pomodoroEvents["onClick:toggle"]()
assert(pomodoroTimers.tick == 1000)
clockNow["device.time"].time24 = "10:24:59"
pomodoroEvents["onTimer:tick"]()
assert(shows(pomodoro(), "00:01"))
clockNow["device.time"].time24 = "10:25:00"
pomodoroEvents["onTimer:tick"]()
assert(shows(pomodoro(), "Sessions today: 1") and shows(pomodoro(), "05:00"))

local todo, todoEvents = fixture("todo-tile", {}, true)
todoEvents["onSubmit:new"]({value = "Milk"})
todoEvents["onSubmit:new"]({value = "Bread"})
todoEvents["onChange:d2"]({value = true})
assert(shows(todo(), "Todo · 1/2 done") and shows(todo(), "✓ Bread"))
todoEvents["onClick:x1"]()
assert(shows(todo(), "Todo · 1/1 done"))

local countdown, countdownEvents = fixture("countdown-tile", clockNow, true)
assert(shows(countdown(), "29 days") and shows(countdown(), "until 2027-01-01"))
countdownEvents["onChange:date"]({value = "2028-02-29"})
assert(shows(countdown(), "453 days"))
countdownEvents["onChange:date"]({value = "2027-02-29"})
assert(shows(countdown(), "453 days"))

local counter, counterEvents = fixture("counter-tile", clockNow, true)
counterEvents["onClick:inc"]()
counterEvents["onClick:inc"]()
assert(shows(counter(), "2 / 8"))
clockNow["device.time"].date = "2026-12-04"
counterEvents["onTimer:day"]()
assert(shows(counter(), "0 / 8") and shows(counter(), "Yesterday: 2"))
local fetchSystem = {["device.info"] = {model = "Google Pixel 9", android = "17", sdk = 37, uptime = 90061},
    ["battery.level"] = 64, ["battery.charging"] = false}
local fetch, fetchEvents = fixture("droidfetch-tile", fetchSystem)
local fetchRows = texts(fetch())
assert(shows(fetch(), "Android 17 (API 37)") and shows(fetch(), "1d 1h 1m") and shows(fetch(), "64%"))
fetchSystem["device.info"] = nil
fetchEvents["onClick:refresh"]()
assert(shows(fetch(), "unavailable") and #fetchRows > 0)
-- Russian interface (ui.language = "ru").
local ru = {["ui.language"] = "ru", ["device.time"] = {date = "2026-12-03", time24 = "10:00:00", time12 = "10:00:00 AM"},
    ["battery.level"] = 50, ["battery.charging"] = true,
    ["device.info"] = {model = "Google Pixel 9", android = "17", sdk = 37, uptime = 60}}
assert(shows(fixture("clock-tile", ru)(), "Часы"))
assert(shows(fixture("battery-tile", ru)(), "Заряжается"))
assert(shows(fixture("pomodoro-tile", ru)(), "Помидор · Фокус"))
local todoRu, todoRuEvents = fixture("todo-tile", ru)
assert(shows(todoRu(), "Задачи · пока пусто"))
todoRuEvents["onSubmit:new"]({value = "Молоко"})
todoRuEvents["onSubmit:new"]({value = "Хлеб"})
todoRuEvents["onChange:d1"]({value = true})
assert(shows(todoRu(), "Задачи · 1 из 2 выполнено"))
local expected = {[1] = "1 день", [2] = "2 дня", [5] = "5 дней", [11] = "11 дней", [21] = "21 день", [22] = "22 дня", [25] = "25 дней"}
for n, text in pairs(expected) do
    local countdown, events = fixture("countdown-tile", ru)
    -- Pick a date n days after today by adding n to the day of month in December 2026.
    local day = 3 + n
    local date = day <= 31 and ("2026-12-" .. (day < 10 and "0" or "") .. day) or ("2027-01-" .. ((day - 31) < 10 and "0" or "") .. (day - 31))
    events["onChange:date"]({value = date})
    assert(shows(countdown(), text), "countdown " .. n)
end
assert(shows(fixture("counter-tile", ru)(), "Вода"))
assert(shows(fixture("droidfetch-tile", ru)(), "50% · заряжается"))
local swTime = {["device.time"] = {date = "2026-12-05", time24 = "10:00:00", time12 = "10:00:00 AM"}}
local stopwatch, swEvents, swTimers = fixture("stopwatch-tile", swTime, true)
assert(shows(stopwatch(), "00:00") and swTimers.tick == nil)
swEvents["onClick:toggle"]()
assert(swTimers.tick == 1000)
swTime["device.time"].time24 = "10:01:05"
swEvents["onClick:lap"]()
assert(shows(stopwatch(), "01:05") and shows(stopwatch(), "Lap 1  01:05"))

local calc, calcEvents = fixture("calculator-tile", {}, true)
for _, id in ipairs({"d1", "d2", "add", "d8", "eq"}) do calcEvents["onClick:" .. id]() end
assert(shows(calc(), "20"))
for _, id in ipairs({"div", "d0", "eq"}) do calcEvents["onClick:" .. id]() end
assert(shows(calc(), "Error"))
for _, id in ipairs({"clr", "d1", "dot", "d5", "mul", "d4", "eq"}) do calcEvents["onClick:" .. id]() end
assert(shows(calc(), "6"))

local note, noteEvents = fixture("note-tile", {["ui.language"] = "ru"}, true)
assert(shows(note(), "Заметка"))
noteEvents["onSubmit:text"]({value = "Молоко"})
assert(shows(note(), "Молоко"))
local wc = fixture("worldclock-tile", {["device.time"] = {date = "2026-12-05", time24 = "18:00:00", time12 = "6:00:00 PM", utcOffset = 180}}, true)
assert(shows(wc(), "15:00") and shows(wc(), "00:00  +1"))
assert(shows(fixture("worldclock-tile", swTime)(), "Update HyprDroid for world time"))
local weather = fixture("weather-tile", {["weather.now"] = {place = "Moscow, Russia", temp = -3.2, code = 73, updated = "14:05"}})
assert(shows(weather(), "−3°") and shows(weather(), "Snow"))
assert(shows(fixture("weather-tile", {})(), "Choose a place: Settings → Weather"))
local mediaNow = {["media.now"] = {title = "Song", artist = "Artist", playing = true}}
local player, playerEvents, playerTimers = fixture("media-tile", mediaNow)
assert(shows(player(), "Song") and shows(player(), "Artist"))
playerEvents["onClick:toggle"]()
assert(playerTimers["@media"] == "pause")
mediaNow["media.now"].playing = false
playerEvents["onClick:toggle"]()
assert(playerTimers["@media"] == "play")
playerEvents["onClick:next"]()
assert(playerTimers["@media"] == "next")
assert(shows(fixture("media-tile", {})(), "Turn on: Settings → Media for modules"))
print("All official tile contracts verified (en, ru)")
