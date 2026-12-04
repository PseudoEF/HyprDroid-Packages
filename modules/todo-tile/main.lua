-- Todo: up to four short tasks. The v2 sandbox has no standard library, so text that is
-- too long is refused rather than cut. Worst case (every byte JSON-escaped) the state
-- is 4 x (88 + 8) + 99 + 12 bytes and stays under the 512-byte Core limit.
local MAX_ITEMS, MAX_BYTES = 4, 44

-- Interface language from HyprDroid (ui.language, part of ui.tile); English is the default.
local EN = {
    empty = "Todo · nothing yet",
    title = "Todo · ",
    of = "/",
    done = " done",
    add = "Add",
    full = "List is full",
    clear = "Clear done",
    tooLong = "Too long: up to ",
    bytes = " bytes",
}
local RU = {
    empty = "Задачи · пока пусто",
    title = "Задачи · ",
    of = " из ",
    done = " выполнено",
    add = "Добавить",
    full = "Список заполнен",
    clear = "Убрать выполненные",
    tooLong = "Слишком длинно: до ",
    bytes = " байт",
}
local function T()
    return system.get("ui.language") == "ru" and RU or EN
end

local function int(n)
    return (n // 1) | 0
end

local function load()
    local list, mask, n = {}, int(state.get("done", 0)), 0
    for i = 1, MAX_ITEMS do
        local text = state.get("t" .. i, "")
        if text ~= "" then
            n = n + 1
            list[n] = {text = text, done = mask & (1 << (i - 1)) ~= 0}
        end
    end
    return list, n
end

local function save(list, n)
    local mask = 0
    for i = 1, MAX_ITEMS do
        local item = i <= n and list[i] or nil
        state.set("t" .. i, item and item.text or "")
        if item and item.done then mask = mask | (1 << (i - 1)) end
    end
    state.set("done", mask)
end

local function render()
    local list, n = load()
    local done = 0
    for i = 1, n do if list[i].done then done = done + 1 end end
    local children = {{type = "text", value = n == 0 and T().empty
        or (T().title .. done .. T().of .. n .. T().done)}}
    for i = 1, n do
        local item = list[i]
        children[#children + 1] = {type = "row", children = {
            {type = "switch", id = "d" .. i, value = item.done},
            {type = "text", value = item.done and ("✓ " .. item.text) or item.text},
            {type = "button", id = "x" .. i, text = "×"},
        }}
    end
    if n < MAX_ITEMS then
        children[#children + 1] = {type = "row", children = {
            {type = "textInput", id = "new", value = state.get("draft", "")},
            {type = "button", id = "add", text = T().add},
        }}
        if state.get("long", false) then
            children[#children + 1] = {type = "text", value = T().tooLong .. MAX_BYTES .. T().bytes}
        end
    else
        children[#children + 1] = {type = "text", value = T().full}
    end
    if done > 0 then children[#children + 1] = {type = "button", id = "clear", text = T().clear} end
    hypr.ui.render({type = "column", children = children})
end

local function setDraft(text)
    local fits = #text <= MAX_BYTES
    state.set("long", not fits)
    if fits then state.set("draft", text) end
    return fits
end

local function add(text)
    local list, n = load()
    if text ~= "" and n < MAX_ITEMS and setDraft(text) then
        list[n + 1] = {text = text, done = false}
        save(list, n + 1)
        state.set("draft", "")
    end
    render()
end

hypr.ui.on("onChange", "new", function(event)
    setDraft(event.value)
    render()
end)
hypr.ui.on("onSubmit", "new", function(event) add(event.value) end)
hypr.ui.on("onClick", "add", function() add(state.get("draft", "")) end)
hypr.ui.on("onClick", "clear", function()
    local list, n = load()
    local kept, k = {}, 0
    for i = 1, n do
        if not list[i].done then k = k + 1; kept[k] = list[i] end
    end
    save(kept, k)
    render()
end)
for i = 1, MAX_ITEMS do
    hypr.ui.on("onChange", "d" .. i, function(event)
        local list, n = load()
        if list[i] then list[i].done = event.value; save(list, n) end
        render()
    end)
    hypr.ui.on("onClick", "x" .. i, function()
        local list, n = load()
        if list[i] then
            for j = i, n - 1 do list[j] = list[j + 1] end
            save(list, n - 1)
        end
        render()
    end)
end
render()
