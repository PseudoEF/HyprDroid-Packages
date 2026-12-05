-- Note: one short note on the home screen (a text field holds up to 128 bytes in Plugin API v2).
-- Interface language from HyprDroid (ui.language, part of ui.tile); English is the default.
local EN = {title = "Note", empty = "Tap Edit to write a note", edit = "Edit", clear = "Clear"}
local RU = {title = "Заметка", empty = "Нажмите «Изменить», чтобы написать", edit = "Изменить", clear = "Очистить"}
local function T()
    return system.get("ui.language") == "ru" and RU or EN
end

local function render()
    local text = state.get("text", "")
    local editing = state.get("edit", false)
    local children = {
        {type = "text", value = T().title},
        {type = "text", value = text ~= "" and text or T().empty},
        {type = "row", children = {
            {type = "text", value = T().edit},
            {type = "switch", id = "edit", value = editing},
        }},
    }
    if editing then
        children[#children + 1] = {type = "textInput", id = "text", value = text}
        if text ~= "" then children[#children + 1] = {type = "button", id = "clear", text = T().clear} end
    end
    hypr.ui.render({type = "column", children = children})
end

-- Core sends onChange after a pause in typing and onSubmit on Done; both carry the full text.
local function save(event)
    state.set("text", event.value)
    render()
end
hypr.ui.on("onChange", "text", save)
hypr.ui.on("onSubmit", "text", save)
hypr.ui.on("onChange", "edit", function(event)
    state.set("edit", event.value)
    render()
end)
hypr.ui.on("onClick", "clear", function()
    state.set("text", "")
    render()
end)
hypr.ui.on("onResume", "", render)
render()
