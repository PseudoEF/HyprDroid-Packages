-- Media: the track playing in any player, with previous, play/pause and next. HyprDroid reads the
-- active media session (Settings → Media for modules) and performs media.control after this run.
-- Interface language from HyprDroid (ui.language, part of ui.tile); English is the default.
local EN = {title = "Media", nothing = "Nothing is playing", off = "Turn on: Settings → Media for modules"}
local RU = {title = "Медиа", nothing = "Ничего не играет", off = "Включите: Настройки → Медиа для модулей"}
local function T()
    return system.get("ui.language") == "ru" and RU or EN
end

local ticking = false
local function render()
    local now = system.get("media.now")
    local children = {{type = "text", value = T().title}}
    if now then
        children[#children + 1] = {type = "text", value = now.title}
        if now.artist ~= "" then children[#children + 1] = {type = "text", value = now.artist} end
        children[#children + 1] = {type = "row", children = {
            {type = "button", id = "previous", text = "⏮"},
            {type = "button", id = "toggle", text = now.playing and "⏸" or "▶"},
            {type = "button", id = "next", text = "⏭"},
        }}
    else
        children[#children + 1] = {type = "text", value = T().nothing}
        children[#children + 1] = {type = "text", value = T().off}
    end
    hypr.ui.render({type = "column", children = children})
    if not ticking then
        ticking = true
        timer.every("refresh", 5000)
    end
end

hypr.ui.on("onClick", "previous", function() media.control("previous"); render() end)
hypr.ui.on("onClick", "next", function() media.control("next"); render() end)
hypr.ui.on("onClick", "toggle", function()
    local now = system.get("media.now")
    media.control(now and now.playing and "pause" or "play")
    render()
end)
hypr.ui.on("onTimer", "refresh", render)
hypr.ui.on("onResume", "", render)
render()
