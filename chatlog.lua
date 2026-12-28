-- Created by joopez
-- Project: Chatlog v.1.1.0
-- Built for Toribash v.5.76
---/ls chatlog.lua
---/ls chatlog/chatlog.lua
local hookname = "chatlog"
local filePath = "../data/script/chatlog.txt"
-- filePath = "../data/script/chatlog/chatlog.txt"

local function custom_echo(msg, color)
    if color < 10 then color = "0" .. color end
    echo("^" .. COLORS.BLOSSOM .. "[Chatlog] ^" .. color .. msg)
end

-- a new /ls replaces the running one and goes on with its log
local running = CHATLOG
local sameLog = running and running.path == filePath
local file = Files.Open(filePath, sameLog and FILES_MODE_APPEND or FILES_MODE_WRITE)
if not file.data then -- Files.Open always returns a File; data is nil when the open failed
    custom_echo("failed to open file", COLORS.RED)
    return -- a running one stays
end
file:close()
if running then pcall(running.quit) end
remove_hooks(hookname)

local Chatlog = { path = filePath, lines = sameLog and running.lines or 0, paused = false }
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

local dir, logName = filePath:match("^(.-)([^/]*)$")
local base, ext = logName:match("^(.+)(%.[^.]*)$")
if not base then base, ext = logName, "" end

local waiting = "" -- lines the file hasn't taken: a program that has it open can keep it from being written

local function writeWaiting()
    local log = Files.Open(filePath, FILES_MODE_APPEND)
    if log:writeLine(waiting) then waiting = "" end -- false when the file didn't open
    log:close()
end

local function refresh()
    local state = Chatlog.paused and "Paused" or "Logging to " .. logName
    if waiting ~= "" then state = "Can't write to " .. logName end
    status:addAdaptedText(true, state, nil, nil, FONT, LEFTMID, TEXT)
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
    while Files.Exists(dir .. name .. (n > 1 and "_" .. n or "") .. ext) do n = n + 1 end -- same second
    name = name .. (n > 1 and "_" .. n or "") .. ext
    local copy = text ~= "" and Files.Open(dir .. name, FILES_MODE_WRITE)
    if not copy or not copy.data then return setMessage("Couldn't save a copy") end
    copy:writeLine(text .. waiting)
    copy:close()
    setMessage("Saved " .. name)
end

local function clearLog()
    local log = Files.Open(filePath, FILES_MODE_WRITE)
    if not log.data then return setMessage("Couldn't clear the log") end
    log:close()
    Chatlog.lines, waiting = 0, ""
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
    if waiting ~= "" then writeWaiting() end
    if Chatlog.confirm and not Chatlog.confirm.destroyed then Chatlog.confirm:kill() end
    if CHATLOG == Chatlog then CHATLOG = nil end
    if not Chatlog.silent then custom_echo("chat logging stopped", COLORS.VIOLET) end
end

function Chatlog.quit()
    Chatlog.silent = true
    window:kill()
end

---Without the color codes the chat hides (^ or ~ and two digits, % and three) and the line break some server lines end in
local function plain(line)
    return (line:gsub("[\r\n]+$", ""):gsub("([%^~%%])%d%d(%d?)", function(mark, third)
        if mark ~= "%" then return third end
        if third ~= "" then return "" end
    end))
end

local function logLine(line)
    waiting = waiting .. os.date("[%Y-%m-%d %H:%M:%S] ") .. plain(line) .. "\n"
    Chatlog.lines = Chatlog.lines + 1
    writeWaiting()
    refresh()
end

-- console_post has the chat's own lines. console alone misses the ones the profanity filter rewrote (on by default)
-- and gets replies that other scripts hide. An echo comes to console_post twice: cut to 299 characters, then whole
local ECHO_CUT = 299
local seen, echoed, last
add_hook("console", hookname, function(line) seen, echoed = line, nil end)
add_hook("console_post", hookname, function(line, msgType, tab)
    -- "... disconnected" comes again for the player's whisper tab
    local again = tab ~= 0 and msgType == MSGTYPE.SERVER and line == last
    last = line
    if again then return end
    local fromEcho = line == seen and msgType == MSGTYPE.INGAME
    seen = nil
    if fromEcho and utf8.len(line) == ECHO_CUT then return end
    if line == echoed then
        echoed = nil
        return
    end
    echoed = fromEcho and line or nil
    if Chatlog.paused then return end
    -- tab 0 is the room, 1 to 7 whispers, each named after the other player. With all taken a whisper comes to the room's
    if tab > 0 or msgType == MSGTYPE.WHISPER then
        local other = tab > 0 and tab < 8 and get_chat_tab_name(tab) or ""
        local sender = line:match("^<([^>]*)>")
        local sent = sender and other ~= "" and sender ~= other
        line = (sent and "[whisper to " .. other .. "] " or "[whisper] ") .. line
    end
    logLine(line)
end)

-- a smaller game window would leave this one outside it, where F1 can't help
add_hook("resolution_changed", hookname, function()
    window:moveTo(math.max(0, math.min(window.pos.x, WIN_W - W)), math.max(0, math.min(window.pos.y, WIN_H - H)))
end)

add_hook("key_up", hookname, function(key)
    if key ~= 282 then return end -- F1, not swallowed: other scripts' windows toggle too
    if window.displayed then window:hide(true) else window:show(true) end
end)

refresh()
custom_echo("chat logging started", COLORS.VIOLET)
