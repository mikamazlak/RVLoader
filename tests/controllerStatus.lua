-- Run from the repository root with Lua 5.4.
package.path = "driveRoot/rvloader/themes/Mazlaks Refresh beta/?.lua;" .. package.path

local now, gc, wii, down = 0, {}, {}, {}
local saved, writable = true, true
local writes, reboots, lastSave = 0, 0, nil
local labels, crossed, opacity, segments, wheelDrawn, switchedTo
local colors, fontColor, sizes, images = {}, 0xFFFFFFFF, {}, {}
local stick = {x = 0, y = 0}
local levels, requests = {[0] = 116, [1] = 0, [3] = 85}, 0
local probes = 0
local devices = {
    slotA = {megabits = 4, blocks = 59}, slotB = "other",
    usb0 = "highSpeed", usb1 = "empty", sd = "locked"
}
local settings = setmetatable({}, {__index = _G})
local function noop() end
local function absent() return false end
Sys = {
    debug = noop,
    reboot = function() reboots = reboots + 1 end,
    getPeripheralStatus = function()
        probes = probes + 1
        return devices
    end
}
Pad = {
    isConnected = function(i) return gc[i] == true end,
    wiiType = function(i) return wii[i] end,
    wiiBattery = function(i, refresh)
        assert(wii[i])
        if refresh then requests = requests + 1 end
        return levels[i], i == 3
    end,
    gensubStick = function(i) assert(i == 0); return stick end,
    gendown = function() return down end
}
Time = {getms = function() return now end, available = absent}
Gui = {
    getScreenSize = function() return {x = 640, y = 480} end,
    switchToElement = function(id) switchedTo = id end
}
Gcp = {isUpdating = absent, isV1 = absent, isV2 = absent}
PMS2 = {isConnected = absent}
UAMP = {isConnected = absent}
Anim = {new = noop, addStep = noop, addReturnToHomeStep = noop, resume = noop}
Theme = {
    getThemes = function() return {"main", "Mazlaks Refresh beta"} end,
    getLoadedTheme = function() return "Mazlaks Refresh beta" end,
    getBackgrounds = function() return {"test.png"} end,
    getLoadedBackground = function() return "None" end,
    getWiiLoadingScreen = function() return 0 end,
    getGameLandingPages = function() return true, true end,
    getControllerPopups = function() return saved end,
    saveLoaderConfig = function(values)
        writes, lastSave = writes + 1, values
        if writable then saved = values.controllerPopups end
        return writable
    end,
    sendMessage = function(target, msg)
        if target == "SettingsView" then return settings.handleMessage(msg) end
        assert(target == "TopBar")
        handleMessage(msg)
    end
}
Gfx = {
    loadFont = noop, setFontVerticalAlignment = noop, getFontVerticalAlignment = noop,
    setFontColor = function(_, color) fontColor = color end,
    getFontColor = function() return fontColor end,
    getTextWidth = function(_, text) return #text * 10 end,
    pushScissorBox = noop, popScissorBox = noop,
    getCurMatrix = function() return {[2] = {[4] = 80}} end,
    getCurScissorBox = function() return {y = 80, height = 400} end,
    loadImage = function(path) return path end,
    resizeImage = function(image, w, h) sizes[image] = {w, h} end,
    getImageSize = function() return 314, 314 end,
    pushMatrix = noop, popMatrix = noop, translate = noop, rotate = noop,
    drawImage = function(image)
        if image == main_wheel then wheelDrawn = true end
    end,
    drawImageAlpha = function(image, x, y, alpha)
        images[image] = {w = sizes[image][1], h = sizes[image][2], alpha = alpha}
    end,
    WHITE = 0xFFFFFFFF,
    RGBA8 = function(r, g, b, a) return (r << 24) | (g << 16) | (b << 8) | (a or 255) end,
    drawRectangle = function(_, _, w, h, color)
        if not opacity then opacity = color & 255 end
        if w == 7 and h == 10 then segments = segments + 1 end
    end,
    drawLine = function() crossed = true end,
    print = function(_, _, _, text)
        labels[text] = (labels[text] or 0) + 1
        colors[text] = fontColor
    end
}

require 'scripts/topbar'
init()
assert(loadfile(package.searchpath("scripts/settings", package.path), "t", settings))()
settings.init()
local loader, menu, status = table.unpack(settings.settingMenus.menuClasses)
settings.selected = 2
local function press(button, target)
    target = target or menu
    down = {[button] = true}
    target:handleInputs(true)
    handleInputs(false)
    down = {}
end

local function frame(ms)
    now, labels, images, crossed = 45000 + ms, {}, {}, false
    opacity, segments, wheelDrawn = nil, 0, false
    draw(false)
    return labels.GC ~= nil
end

local function drawMenu(target)
    labels, colors = {}, {}
    target:draw(true)
end

local function checkIcon(name, scale, alpha)
    local image = images["assets/" .. name .. ".png"]
    assert(image and image.w == 22 * scale and image.h == 18 * scale and image.alpha == alpha, name)
end

-- A handshake first seen during startup must stay quiet even if confirmed later.
for i = 0, 3 do gc[i], wii[i] = true, "remote" end
wii[0] = nil
assert(not frame(0) and not frame(100))
wii[0] = "nunchuk"
assert(not frame(2999) and not frame(3099))
wii[0], wii[2] = "remote", "guitar"
frame(3500)
assert(frame(3600) and labels["1"] == 2 and labels["4"] == 2)
assert(frame(8600) and opacity == 255)
assert(frame(8725) and opacity > 0 and opacity < 255)
checkIcon("gamecube", 1, opacity)
checkIcon("guitar", 1, opacity)
assert(not frame(8850) and requests == 0)

-- One failed GC scan and a Wii handshake must not create a new notification.
gc[0], wii[0] = false, nil
frame(10200)
gc[0] = true
assert(not frame(10400))
wii[0] = "remote"
assert(not frame(10600))

-- Accessory changes restart the popup, but each removal expires independently.
gc[3] = false
frame(11000)
assert(frame(11100) and crossed)
wii[2] = false
frame(12000)
assert(frame(12100) and crossed)
checkIcon("gamecube_disconnected", 1, 255)
checkIcon("guitar_disconnected", 1, 255)
wii[0] = "nunchuk"
frame(15000)
assert(frame(15100) and crossed)
assert(frame(16350) and crossed)
assert(frame(17350) and not crossed)
assert(frame(20100) and opacity == 255 and not frame(20350))

press("BUTTON_DOWN")
press("BUTTON_A")
assert(not frame(25200) and labels.Connected == 6 and labels["Not connected"] == 2)
assert(labels["Remote + Nunchuk"] == 1 and labels["GameCube controller"] == 3)
checkIcon("gamecube", 2, 255)
-- Three Remotes: saturated, unavailable, and reporting a critical battery.
assert(labels.Battery and labels["N/A"] == 1 and segments == 5 and requests == 3)
levels[0] = 50
wii[0] = "classic"
frame(25300)
assert(not frame(25400) and labels["Remote + Classic"] == 1)
assert(segments == 3 and requests == 3)
press("BUTTON_B")
assert(not frame(25500) and not labels["Controller status"])

-- Only Loader stages changes. Backing out or failing a save must not apply them.
drawMenu(menu)
assert(labels["Controller status"] and not labels["Controller popups"])
loader.selected = loader.selectionEmu.controllerPopups
press("BUTTON_A", loader)
drawMenu(loader)
assert(labels["Controller popups"] and colors["Off (unsaved)"] == 0xA0A0A0FF)
assert(colors["Save config"] == 0xFFD152FF and colors["Boot priiloader"] == 0xA0A0A0FF)
press("BUTTON_B", loader)
assert(saved and writes == 0)
press("BUTTON_DOWN", loader)
writable = false
press("BUTTON_A", loader)
drawMenu(loader)
assert(writes == 1 and saved and labels["Save failed - A to retry"] and labels["Off (unsaved)"])
assert(colors["Save config"] == 0xFFD152FF and reboots == 0)
wii[0] = "remote"
frame(25600)
assert(frame(25700))
writable = true
press("BUTTON_A", loader)
drawMenu(loader)
assert(labels.Off and not labels["Save failed - A to retry"] and not labels["Off (unsaved)"])
assert(lastSave.background == "None" and lastSave.theme == "Mazlaks Refresh beta")
assert(lastSave.gcLanding and lastSave.wiiLanding and lastSave.wiiLoadScreen == 0)
press("BUTTON_A", loader)
assert(writes == 2 and reboots == 0)
assert(not saved and not frame(25800))
drawMenu(loaderSettings(20, 32, 490, 16))
assert(labels.Off and not labels["Off (unsaved)"])

-- The live page stays available while disabled, without re-enabling notifications.
wii[0] = false
frame(25900)
assert(not frame(26000))
press("BUTTON_A")
assert(not frame(26100) and labels.Disconnected == 1)
wii[0] = "nunchuk"
frame(26200)
assert(not frame(26300) and labels["Remote + Nunchuk"] and not labels.Disconnected)
press("BUTTON_B")
wii[1] = "guitar"
frame(26301)
assert(not frame(26401))
loader.selected = loader.selectionEmu.wiiLanding
press("BUTTON_RIGHT", loader)
press("BUTTON_DOWN", loader)
press("BUTTON_LEFT", loader)
press("BUTTON_DOWN", loader)
assert(writes == 2 and not saved)
press("BUTTON_A", loader)
assert(writes == 3 and saved and not lastSave.wiiLanding and lastSave.gcLanding and reboots == 0)
assert(not frame(26450))
wii[0] = "remote"
assert(not frame(26460) and frame(26560))

-- Left/Right no longer changes pages or probes storage.
press("BUTTON_A")
press("BUTTON_RIGHT")
frame(26576)
assert(labels["Controller status"] and labels["Remote + Guitar"] and not labels["1 / 2"])
checkIcon("guitar", 2, 255)
press("BUTTON_LEFT")
frame(28500)
assert(labels["Controller status"] and not labels["Peripheral status"] and probes == 0)

-- The wheel must draw over the controller page and clear both views' state on exit.
stick.x = 100
handleInputs(false)
frame(28516)
assert(labels["Controller status"] and wheelDrawn)
frame(29500)
handleInputs(false)
frame(30500)
handleInputs(false)
assert(switchedTo == "WiiGamesView" and not menu.showingStatus)
stick.x = 0
handleInputs(false)
assert(not frame(31516) and not labels["Controller status"] and not wheelDrawn and probes == 0)
press("BUTTON_A")
frame(31600)
assert(labels["Controller status"])
press("BUTTON_B")

-- Status refreshes at most once per second, even without an MX chip.
drawMenu(status)
assert(probes == 1 and labels["Card slot A: Connected - 59 blocks (4 Mbit)"])
assert(labels["Card slot B: Connected - Not a memory card"] and labels["USB port 1: Empty"])
assert(labels["USB port 0: Connected - High speed (480 Mb/s)"] and labels["SD card: Connected - Locked"])
devices = {slotA = "busy", slotB = "empty", usb0 = "unavailable", usb1 = "lowSpeed", sd = "highCapacity"}
frame(32599)
drawMenu(status)
assert(probes == 1 and labels["SD card: Connected - Locked"])
frame(32600)
drawMenu(status)
assert(probes == 2 and labels["Card slot A: Checking"] and labels["USB port 0: Unavailable"])
assert(labels["USB port 1: Connected - Low speed (1.5 Mb/s)"] and labels["SD card: Connected - High capacity"])
assert(not frame(32800) and probes == 2)

-- The tester reads the actual analog channels, including neutral and negative values.
leftColumnWidth = 150
local main, sub = {x = -128, y = 127}, {x = 0, y = -93}
local held, rumble = {}, false
Pad.held = function() return {} end
Pad.genheld = function() return held end
Pad.setRumble = function(i, on) assert(i == 0); rumble = on end
Pad.stick = function(i) assert(i == 0); return main end
Pad.subStick = function(i) assert(i == 0); return sub end
Pad.triggers = function() return {l = 72, r = 150} end
press("BUTTON_UP")
stick.x = 100
handleInputs(false)
frame(32808)
assert(wheelDrawn)
press("BUTTON_A")
frame(32816)
assert(not wheelDrawn)
menu:draw(true)
assert(labels["Stick  X: -128"] and labels["Y: 127"] and labels["C-Stick  X: 0"] and labels["Y: -93"])
assert(labels["72"] and labels["150"])
main.x, main.y, sub.x, sub.y = 76, 0, -10, 5
held = {BUTTON_A = true, BUTTON_B = true}
press("BUTTON_B")
frame(32832)
menu:draw(true)
assert(rumble and not wheelDrawn)
assert(labels["Stick  X: 76"] and labels["Y: 0"] and labels["C-Stick  X: -10"] and labels["Y: 5"])
stick.x = 0
held = {TRIGGER_L = true, TRIGGER_R = true}
press("TRIGGER_R")
frame(32848)
assert(not menu.runningButtonsTester and not rumble and not wheelDrawn)
stick.x = 100
handleInputs(false)
frame(32864)
assert(wheelDrawn)

-- Even a full complement of hardware fits the 400-pixel settings column.
local function present() return true end
Gcp.isV2, UAMP.isConnected, Time.available = present, present, present
PMS2 = {
    isConnected = present, isLite = absent, CHG_STAT_FAST_CHG = 2,
    getChargeStatus = function() return 2 end, getSOC = function() return 75 end,
    getVCell = function() return 3900 end, getCurrent = function() return -456 end
}
devices.usb0, devices.sd = "fullSpeed", "standardCapacity"
now = now + 1000
drawMenu(loader)
assert(probes == 2)
drawMenu(status)
assert(probes == 3 and labels["MX-Chip detected"] and labels["GC+2.0 detected"] and labels["UAMP HUD detected"])
assert(labels["USB port 0: Connected - Full speed (12 Mb/s)"] and labels["SD card: Connected - Standard capacity"])
assert(labels["PMS2 detected"] and labels.Charging and labels["Battery current: -456 mA"])
assert(status.menuSystem.lineCount == 13 and 13 * status.menuSystem.lineHeight <= 400)

print("Controller status tests passed")
