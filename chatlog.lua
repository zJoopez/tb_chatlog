-- Created by joopez
-- Project: Chatlog v.1.1.0
-- Built for Toribash v.5.76
---/ls chatlog.lua
---/ls chatlog/chatlog.lua
local hookname = "chatlog"
local filePath = "../data/script/chatlog.txt"
-- filePath = "../data/script/chatlog/chatlog.txt"

-- a new /ls replaces the running one
if CHATLOG then pcall(CHATLOG.quit) end
remove_hooks(hookname)

local function custom_echo(msg, color)
    if color < 10 then color = "0" .. color end
    echo("^" .. COLORS.BLOSSOM .. "[Chatlog] ^" .. color .. msg)
end

local file = Files.Open(filePath, FILES_MODE_WRITE)
if not file.data then -- Files.Open always returns a File; data is nil when the open failed
    custom_echo("failed to open file", COLORS.RED)
    return
end
file:close()

local Chatlog = { lines = 0, paused = false }
CHATLOG = Chatlog

-- window: the game's movable one, as in the other joopez scripts. Cross stops logging, F1 shows / hides
local W, PAD, ROW_H, BUTTON_H, GAP = 260, 10, 24, 28, 6
local TOP, TITLE_H, FOOT_GAP, FOOT_H, BOTTOM = 15, 35, 10, 15, 6 -- title and footer as in Replay Focus
local FONT, TEXT = FONTS.LMEDIUM, 0.6
local CONTENT_W = W - 4 - PAD * 2
-- title, status, count, message, buttons, then the footer
local MESSAGE_Y = TOP + TITLE_H + ROW_H * 2
local BUTTONS_Y = MESSAGE_Y + ROW_H + GAP
local FOOT_Y = BUTTONS_Y + BUTTON_H + FOOT_GAP
local H = 2 * 2 + 35 + FOOT_Y + FOOT_H * 2 + BOTTOM -- + frame and bar (spawnMoveableWindow)
local window, area = TBMenu:spawnMoveableWindow({ x = WIN_W - W - 10, y = 100, w = W, h = H })
-- interactive: clicks between the buttons don't reach the fight behind
local body = area:addChild({ interactive = true })
local function addLine(y)
    return body:addChild({ pos = { PAD, y }, size = { CONTENT_W, ROW_H } })
end
local function addButton(i, onClick)
    local w = (CONTENT_W - GAP * 2) / 3
    local button = body:addChild({
        pos = { PAD + (i - 1) * (w + GAP), BUTTONS_Y },
        size = { w, BUTTON_H },
        interactive = true,
        bgColor = TB_MENU_DEFAULT_DARKER_COLOR,
        hoverColor = TB_MENU_DEFAULT_LIGHTER_COLOR,
        pressedColor = TB_MENU_DEFAULT_DARKEST_COLOR,
        shapeType = ROUNDED,
        rounded = 4,
    })
    button:addMouseUpHandler(onClick)
    return button
end
local title = body:addChild({ pos = { PAD, TOP }, size = { CONTENT_W, 30 } })
title:addAdaptedText(true, "Chatlog", nil, nil, FONTS.MEDIUM, CENTER, 0.9)
local status = addLine(TOP + TITLE_H)
local count = addLine(TOP + TITLE_H + ROW_H)
local messageLine = addLine(MESSAGE_Y)
for i, text in ipairs({ "F1 shows/hides window", "script by joopez" }) do
    local line = body:addChild({ pos = { PAD, FOOT_Y + (i - 1) * FOOT_H }, size = { CONTENT_W, FOOT_H } })
    line:addAdaptedText(true, text, nil, nil, FONTS.SMALL, CENTER, 0.8)
end

local dir, base = filePath:match("^(.-)([^/]+)%.txt$")

local function refresh()
    status:addAdaptedText(true, Chatlog.paused and "Paused" or "Logging to " .. base .. ".txt", nil, nil, FONT, LEFTMID, TEXT)
    local lines = Chatlog.lines == 1 and " line" or " lines"
    count:addAdaptedText(true, Chatlog.lines .. lines .. " in the log", nil, nil, FONT, LEFTMID, TEXT)
    Chatlog.pauseButton:addAdaptedText(false, Chatlog.paused and "Resume" or "Pause", nil, nil, FONT, CENTERMID, TEXT)
end

local function setMessage(text)
    messageLine:addAdaptedText(true, text, nil, nil, FONT, LEFTMID, TEXT)
end

---Writes the log as it is now to base_<date>_<time>.txt beside it
local function saveCopy()
    if Chatlog.lines == 0 then return setMessage("Nothing to save yet") end
    local content = Files.Open(filePath, FILES_MODE_READONLY)
    local text = content:readAll(true) -- "" when it couldn't be read
    content:close()
    local name = base .. os.date("_%Y-%m-%d_%H-%M-%S")
    local n = 1
    while Files.Exists(dir .. name .. (n > 1 and "_" .. n or "") .. ".txt") do n = n + 1 end -- same second
    name = name .. (n > 1 and "_" .. n or "") .. ".txt"
    local copy = text ~= "" and Files.Open(dir .. name, FILES_MODE_WRITE)
    if not copy or not copy.data then return setMessage("Couldn't save a copy") end
    copy:writeLine(text)
    copy:close()
    setMessage("Saved " .. name)
end

local function clearLog()
    local log = Files.Open(filePath, FILES_MODE_WRITE)
    if not log.data then return setMessage("Couldn't clear the log") end
    log:close()
    Chatlog.lines = 0
    refresh()
    setMessage("Log cleared")
end

---The game's confirm popup. Enter and Esc answer it too
local function askFirst(question, onYes)
    local overlay = TBMenu:showConfirmationWindow(question, onYes, nil, nil, nil, TB_MENU_HUB_GLOBALID)
    -- the game opens chat on any Enter a focused text field doesn't take, so a hidden one takes it
    local field = overlay:addChild({ size = { 1, 1 }, textfield = true, textfieldsingleline = true })
    field:addCustomDisplay(function() field.keyboard = true end) -- any click takes the focus off it
    field:addEnterAction(function()
        overlay:kill()
        onYes()
    end)
    field:addKeyboardHandlers(nil, function(key)
        if key == 27 then overlay:kill() end
    end)
    local gameKillAction = overlay.killAction
    overlay.killAction = function()
        if gameKillAction then gameKillAction() end
        -- toriui can keep a killed field, and the game's keys then stay blocked
        for i = #UIKeyboardHandler, 1, -1 do
            if UIKeyboardHandler[i] == field then table.remove(UIKeyboardHandler, i) end
        end
        if field.menuKeyboardId then field:disableMenuKeyboard() end
    end
    for _, element in ipairs(UIKeyboardHandler) do element.keyboard = element.permanentListener end
    field.keyboard = true
    field:enableMenuKeyboard()
    return overlay
end

Chatlog.pauseButton = addButton(1, function()
    Chatlog.paused = not Chatlog.paused
    refresh()
end)
addButton(2, saveCopy):addAdaptedText(false, "Save copy", nil, nil, FONT, CENTERMID, TEXT)
addButton(3, function()
    if Chatlog.lines == 0 then return setMessage("The log is empty") end
    if Chatlog.confirm and not Chatlog.confirm.destroyed then return end
    Chatlog.confirm = askFirst("Clear the chat log?\nLines you haven't saved will be lost.", clearLog)
end):addAdaptedText(false, "Clear", nil, nil, FONT, CENTERMID, TEXT)

-- the cross and a new /ls end here
window.killAction = function()
    remove_hooks(hookname)
    if Chatlog.confirm and not Chatlog.confirm.destroyed then Chatlog.confirm:kill() end
    if CHATLOG == Chatlog then CHATLOG = nil end
    if not Chatlog.silent then custom_echo("chat logging stopped", COLORS.VIOLET) end
end

function Chatlog.quit()
    Chatlog.silent = true
    window:kill()
end

add_hook("console", hookname, function(event)
    if Chatlog.paused then return end
    file = Files.Open(filePath, FILES_MODE_APPEND)
    local timestamp = os.date("%Y-%m-%d %H:%M:%S")
    file:writeLine("[" .. timestamp .. "] " .. tostring(event))
    file:close()
    Chatlog.lines = Chatlog.lines + 1
    refresh()
end)

add_hook("key_up", hookname, function(key)
    if key ~= 282 then return end -- F1, not swallowed: other scripts' windows toggle too
    if window.displayed then window:hide(true) else window:show(true) end
end)

refresh()
custom_echo("chat logging started", COLORS.VIOLET)
