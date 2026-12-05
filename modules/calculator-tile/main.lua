-- Calculator: + − × ÷ with a running result. The v2 sandbox has no tonumber or string
-- functions, so the entry is kept as an integer of digits plus a decimal count.
-- Interface language from HyprDroid (ui.language, part of ui.tile); English is the default.
local EN = {title = "Calculator", error = "Error"}
local RU = {title = "Калькулятор", error = "Ошибка"}
local function T()
    return system.get("ui.language") == "ru" and RU or EN
end

local MAX_DIGITS = 12
local SYMBOL = {add = "+", sub = "−", mul = "×", div = "÷"}

local function int(n)
    return (n // 1) | 0
end

local function power10(k)
    local p = 1
    for _ = 1, k do p = p * 10 end
    return p
end

local function pad(n, width)
    local text = "" .. n
    while #text < width do text = "0" .. text end
    return text
end

-- Entry: digits (integer), frac decimals, dot typed, neg sign.
local function entryValue()
    local value = int(state.get("digits", 0)) / power10(int(state.get("frac", 0)))
    return state.get("neg", false) and -value or value
end

local function entryText()
    local digits, frac = int(state.get("digits", 0)), int(state.get("frac", 0))
    local scale = power10(frac)
    local text = "" .. (digits // scale)
    if state.get("dot", false) then text = text .. "." .. (frac > 0 and pad(digits % scale, frac) or "") end
    return (state.get("neg", false) and "−" or "") .. text
end

local function format(n)
    if n ~= n or n == 1 / 0 or n == -1 / 0 then return nil end
    local negative = n < 0
    local magnitude = negative and -n or n
    local text = (magnitude < 1e15 and magnitude == magnitude // 1) and ("" .. int(magnitude)) or ("" .. magnitude)
    return (negative and "−" or "") .. text
end

local function clearEntry()
    state.set("digits", 0)
    state.set("frac", 0)
    state.set("dot", false)
    state.set("neg", false)
    state.set("typed", false)
end

local function apply(a, op, b)
    if op == "add" then return a + b end
    if op == "sub" then return a - b end
    if op == "mul" then return a * b end
    if op == "div" then return b == 0 and (0 / 0) or a / b end
    return b
end

local function render()
    local display, expression
    if state.get("error", false) then
        display = T().error
    elseif state.get("typed", false) then
        display = entryText()
    else
        display = format(state.get("acc", 0)) or T().error
    end
    local op = state.get("op", "")
    expression = op ~= "" and ((format(state.get("acc", 0)) or "") .. " " .. SYMBOL[op]) or " "
    local function key(id, text) return {type = "button", id = id, text = text} end
    hypr.ui.render({type = "column", children = {
        {type = "text", value = expression},
        {type = "text", value = display},
        {type = "row", children = {key("clr", "C"), key("del", "⌫"), key("div", "÷"), key("mul", "×")}},
        {type = "row", children = {key("d7", "7"), key("d8", "8"), key("d9", "9"), key("sub", "−")}},
        {type = "row", children = {key("d4", "4"), key("d5", "5"), key("d6", "6"), key("add", "+")}},
        {type = "row", children = {key("d1", "1"), key("d2", "2"), key("d3", "3"), key("eq", "=")}},
        {type = "row", children = {key("neg", "±"), key("d0", "0"), key("dot", ".")}},
    }})
end

local function digit(d)
    if state.get("error", false) then state.set("error", false); state.set("op", ""); state.set("acc", 0) end
    if not state.get("typed", false) then clearEntry(); state.set("typed", true) end
    local digits, frac = int(state.get("digits", 0)), int(state.get("frac", 0))
    local count = 1
    local rest = digits
    while rest >= 10 do rest = rest // 10; count = count + 1 end
    if count >= MAX_DIGITS then return render() end
    state.set("digits", digits * 10 + d)
    if state.get("dot", false) then state.set("frac", frac + 1) end
    render()
end

local function operate(op)
    if state.get("error", false) then return render() end
    local pending = state.get("op", "")
    if state.get("typed", false) then
        local result = pending == "" and entryValue() or apply(state.get("acc", 0), pending, entryValue())
        if not format(result) then
            state.set("error", true)
            clearEntry()
            return render()
        end
        state.set("acc", result)
        clearEntry()
    end
    state.set("op", op == "eq" and "" or op)
    render()
end

for d = 0, 9 do hypr.ui.on("onClick", "d" .. d, function() digit(d) end) end
hypr.ui.on("onClick", "add", function() operate("add") end)
hypr.ui.on("onClick", "sub", function() operate("sub") end)
hypr.ui.on("onClick", "mul", function() operate("mul") end)
hypr.ui.on("onClick", "div", function() operate("div") end)
hypr.ui.on("onClick", "eq", function() operate("eq") end)
hypr.ui.on("onClick", "dot", function()
    if not state.get("typed", false) then clearEntry(); state.set("typed", true) end
    state.set("dot", true)
    render()
end)
hypr.ui.on("onClick", "neg", function()
    if state.get("typed", false) then
        state.set("neg", not state.get("neg", false))
    elseif not state.get("error", false) then
        state.set("acc", -state.get("acc", 0))
    end
    render()
end)
hypr.ui.on("onClick", "del", function()
    if state.get("typed", false) then
        local frac = int(state.get("frac", 0))
        if state.get("dot", false) and frac == 0 then
            state.set("dot", false)
        else
            state.set("digits", int(state.get("digits", 0)) // 10)
            if frac > 0 then state.set("frac", frac - 1) end
        end
    end
    render()
end)
hypr.ui.on("onClick", "clr", function()
    clearEntry()
    state.set("acc", 0)
    state.set("op", "")
    state.set("error", false)
    render()
end)
render()
