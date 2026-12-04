-- Counter: a daily habit tally (water, push-ups, coffee). Optionally restarts every day.
-- Interface language from HyprDroid (ui.language, part of ui.tile); English is the default.
local EN = {
    water = "Water",
    yesterday = "Yesterday: ",
    edit = "Edit",
    goal = "Goal ",
    noGoal = "No goal",
    daily = "Reset daily",
    reset = "Reset to 0",
}
local RU = {
    water = "Вода",
    yesterday = "Вчера: ",
    edit = "Изменить",
    goal = "Цель ",
    noGoal = "Без цели",
    daily = "Сброс каждый день",
    reset = "Обнулить",
}
local function T()
    return system.get("ui.language") == "ru" and RU or EN
end

local MAX_NAME = 32

local function int(n)
    return (n // 1) | 0
end

local function rollover()
    local time = system.get("device.time")
    if not time or not state.get("daily", true) then return end
    local day = state.get("day", "")
    if day ~= time.date then
        if day ~= "" then state.set("yesterday", int(state.get("count", 0))) end
        state.set("count", 0)
        state.set("day", time.date)
    end
end

local ticking = false
local function render()
    rollover()
    local count = int(state.get("count", 0))
    local goal = int(state.get("goal", 8))
    local children = {
        {type = "text", value = state.get("name", T().water)},
        {type = "text", value = goal > 0 and (count .. " / " .. goal) or ("" .. count)},
    }
    if goal > 0 then
        children[#children + 1] = {type = "progress", value = count >= goal and 1 or count / goal}
    end
    children[#children + 1] = {type = "row", children = {
        {type = "button", id = "dec", text = "−1"},
        {type = "button", id = "inc", text = "+1"},
    }}
    local yesterday = state.get("yesterday", nil)
    if state.get("daily", true) and yesterday ~= nil then
        children[#children + 1] = {type = "text", value = T().yesterday .. int(yesterday)}
    end
    local editing = state.get("edit", false)
    children[#children + 1] = {type = "row", children = {
        {type = "text", value = T().edit},
        {type = "switch", id = "edit", value = editing},
    }}
    if editing then
        children[#children + 1] = {type = "textInput", id = "name", value = state.get("name", T().water)}
        children[#children + 1] = {type = "row", children = {
            {type = "text", value = goal > 0 and (T().goal .. goal) or T().noGoal},
            {type = "button", id = "goalDec", text = "−"},
            {type = "button", id = "goalInc", text = "+"},
        }}
        children[#children + 1] = {type = "row", children = {
            {type = "text", value = T().daily},
            {type = "switch", id = "daily", value = state.get("daily", true)},
        }}
        children[#children + 1] = {type = "button", id = "reset", text = T().reset}
    end
    hypr.ui.render({type = "column", children = children})
    if state.get("daily", true) and not ticking then
        ticking = true
        timer.every("day", 60000)
    end
end

local function bump(key, delta, default, limit)
    local value = int(state.get(key, default)) + delta
    state.set(key, value < 0 and 0 or (value > limit and limit or value))
    render()
end

hypr.ui.on("onClick", "inc", function() bump("count", 1, 0, 9999) end)
hypr.ui.on("onClick", "dec", function() bump("count", -1, 0, 9999) end)
hypr.ui.on("onClick", "goalInc", function() bump("goal", 1, 8, 999) end)
hypr.ui.on("onClick", "goalDec", function() bump("goal", -1, 8, 999) end)
hypr.ui.on("onClick", "reset", function() state.set("count", 0); render() end)
hypr.ui.on("onChange", "edit", function(event) state.set("edit", event.value); render() end)
hypr.ui.on("onChange", "daily", function(event) state.set("daily", event.value); render() end)
-- Core sends onChange after a pause in typing and onSubmit on Done; both carry the full text.
local function setName(event)
    if #event.value <= MAX_NAME then state.set("name", event.value) end
    render()
end
hypr.ui.on("onChange", "name", setName)
hypr.ui.on("onSubmit", "name", setName)
hypr.ui.on("onTimer", "day", render)
hypr.ui.on("onResume", "", render)
render()
