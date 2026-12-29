local Status = {enabled = Theme.getControllerPopups(), fullscreen = false}
local holdTime = 5000
local fadeTime = 250
local duration = holdTime + fadeTime
local stableTime = 100
local startupTime = 3000
local batteryRefreshTime = 30000
local slots = {}
local startedAt, popupAt

for i = 1, 8 do
    slots[i] = {kind = false}
end

function Status.configure(enabled, fullscreen)
    Status.enabled, Status.fullscreen = enabled, fullscreen
    popupAt = nil
end

local function sample(slot, kind, now)
    -- A single failed GC scan or an unfinished Wii handshake isn't a removal.
    if kind == nil or kind == slot.kind then
        slot.pending = nil
    elseif kind ~= slot.pending then
        slot.pending, slot.since = kind, now
    elseif now - slot.since >= stableTime then
        slot.removed = not kind and slot.kind or nil
        slot.kind, slot.pending, slot.changedAt = kind, nil, now
        -- Use the first observation, not the end of the debounce period.
        if Status.enabled and not Status.fullscreen and slot.since - startedAt >= startupTime then
            popupAt = now
        end
    end
    if slot.removed and now - slot.changedAt >= duration then
        slot.removed = nil
    end
end

function Status.update(now)
    startedAt = startedAt or now
    for channel = 0, 3 do
        sample(slots[channel + 1], Pad.isConnected(channel) and "gc" or false, now)
        local slot = slots[channel + 5]
        local kind = Pad.wiiType(channel)
        sample(slot, kind, now)
        if Status.fullscreen and slot.kind and kind and Pad.wiiBattery then
            local refresh = not slot.requestedAt or now - slot.requestedAt >= batteryRefreshTime
            local level, critical = Pad.wiiBattery(channel, refresh)
            if refresh then slot.requestedAt = now end
            -- The raw byte can exceed 100. Zero without a low-battery flag can mean no report yet.
            slot.bars = critical and 1 or (level and level > 0 and math.min(4, (level + 24) // 25) or nil)
        else
            slot.bars, slot.requestedAt = nil, nil
        end
    end
    if not popupAt then return end
    local age = now - popupAt
    if age <= holdTime then return 255 end
    if age < duration then return (duration - age) * 255 // fadeTime end
    popupAt = nil
end

local names = {
    gc = "GameCube controller", remote = "Wii Remote", nunchuk = "Remote + Nunchuk",
    classic = "Remote + Classic", guitar = "Remote + Guitar", board = "Balance Board",
    unknown = "Unknown extension"
}
local background = Gfx.RGBA8(0x1F, 0x22, 0x27)
local panel = Gfx.RGBA8(0x31, 0x35, 0x3B)
local connected = Gfx.RGBA8(0x59, 0xED, 0xC7)
local removed = Gfx.RGBA8(0xFF, 0xA0, 0x76)
local empty = Gfx.RGBA8(0x91, 0x99, 0xA4)

local function loadIcon(name)
    return {
        connected = Gfx.loadImage("assets/" .. name .. ".png"),
        removed = Gfx.loadImage("assets/" .. name .. "_disconnected.png")
    }
end

local icons = {gc = loadIcon("gamecube"), guitar = loadIcon("guitar")}

local function withAlpha(color, alpha)
    return (color & ~0xFF) | alpha
end

local function slotColor(slot)
    return slot.kind and connected or slot.removed and removed or empty
end

-- Draw the same 22 x 18 symbols at twice the size on the status page.
local function drawIcon(slot, x, y, scale, alpha)
    local kind = slot.kind or slot.removed
    local color = slotColor(slot)
    local function box(dx, dy, w, h, ink)
        Gfx.drawRectangle(x + dx * scale, y + dy * scale, w * scale, h * scale, withAlpha(ink or color, alpha))
    end

    if not kind then
        box(7, 8, 8, 2)
    elseif icons[kind] then
        local image = slot.kind and icons[kind].connected or icons[kind].removed
        Gfx.resizeImage(image, 22 * scale, 18 * scale)
        if Gfx.drawImageAlpha then
            Gfx.drawImageAlpha(image, x, y, alpha)
        else
            Gfx.drawImage(image, x, y)
        end
    elseif kind == "board" then
        box(0, 3, 22, 12)
        box(10, 3, 2, 12, background)
    else
        local dx = kind == "remote" and 7 or 13
        box(dx, 0, 8, 18)
        box(dx + 1, 4, 6, 2, background)
        box(dx + 3, 2, 2, 6, background)
        box(dx + 3, 10, 2, 2, background)
        if kind == "nunchuk" then
            box(0, 3, 8, 7)
            box(2, 10, 5, 5)
            box(2, 4, 4, 3, background)
            box(4, 15, 2, 3)
            box(6, 16, 7, 2)
        elseif kind == "classic" then
            box(1, 6, 10, 8)
            box(0, 7, 12, 6)
            box(2, 9, 4, 2, background)
            box(3, 8, 2, 4, background)
            box(8, 8, 2, 2, background)
        elseif kind ~= "remote" then
            box(0, 8, 10, 2)
            box(4, 4, 2, 10)
        end
    end
    if slot.removed then
        -- Cross the guitar's neck instead of covering it along its length.
        local bottom = y + 18 * scale
        local y1, y2 = bottom, y
        if kind == "guitar" then y1, y2 = y, bottom end
        Gfx.drawLine(x, y1, x + 22 * scale, y2, 4 * scale, withAlpha(background, alpha))
        Gfx.drawLine(x, y1, x + 22 * scale, y2, 2 * scale, withAlpha(removed, alpha))
    end
end

function Status.drawPopup(font, alpha, w, h)
    local x, y = (w - 432) // 2, h - 94
    Gfx.drawRectangle(x, y, 432, 36, withAlpha(background, alpha))
    Gfx.drawRectangle(x + 215, y + 6, 2, 24, withAlpha(panel, alpha))
    for group = 0, 1 do
        local left = x + 216 * group
        Gfx.setFontColor(font, withAlpha(Gfx.WHITE, alpha))
        Gfx.print(font, left + 10, y + 18, group == 0 and "GC" or "Wii")
        for i = 1, 4 do
            local slot = slots[4 * group + i]
            local sx = left + 42 * i
            Gfx.setFontColor(font, withAlpha(slotColor(slot), alpha))
            Gfx.print(font, sx, y + 18, tostring(i))
            drawIcon(slot, sx + 13, y + 9, 1, alpha)
        end
    end
    Gfx.setFontColor(font, Gfx.WHITE)
end

local function drawBattery(font, x, y, bars)
    if not bars then
        Gfx.setFontColor(font, empty)
        Gfx.print(font, x + 10, y, "N/A")
        return
    end
    Gfx.drawRectangle(x, y - 8, 42, 16, empty)
    Gfx.drawRectangle(x + 42, y - 4, 3, 8, empty)
    Gfx.drawRectangle(x + 1, y - 7, 40, 14, background)
    for i = 0, bars - 1 do
        Gfx.drawRectangle(x + 3 + i * 10, y - 5, 7, 10, bars == 1 and removed or connected)
    end
end

function Status.drawPage(font, titleFont, w, h)
    Gfx.drawRectangle(0, 0, w, h, background)
    Gfx.print(titleFont, 26, 32, "Controller status")
    local rowHeight = (h - 152) // 4
    local width = (w - 68) // 2
    for group = 0, 1 do
        local x = 26 + group * (width + 16)
        Gfx.print(titleFont, x, 78, group == 0 and "GameCube" or "Wii")
        if group == 1 then
            Gfx.setFontColor(font, Gfx.WHITE)
            Gfx.print(font, x + width - 72, 78, "Battery")
        end
        for i = 1, 4 do
            local slot = slots[4 * group + i]
            local y = 100 + (i - 1) * rowHeight
            local center = y + (rowHeight - 8) // 2
            Gfx.drawRectangle(x, y, width, rowHeight - 8, panel)
            Gfx.print(titleFont, x + 14, center, tostring(i))
            drawIcon(slot, x + 42, center - 18, 2, 255)
            Gfx.setFontColor(font, slotColor(slot))
            local kind = slot.kind or slot.removed
            if kind then
                Gfx.print(font, x + 100, center - 12, slot.kind and "Connected" or "Disconnected")
                Gfx.setFontColor(font, Gfx.WHITE)
                Gfx.print(font, x + 100, center + 11, names[kind])
                if group == 1 and slot.kind then
                    drawBattery(font, x + width - 67, center - 12, slot.bars)
                end
            else
                Gfx.print(font, x + 100, center, "Not connected")
            end
        end
    end
    Gfx.setFontColor(font, Gfx.WHITE)
    Gfx.print(font, 26, h - 30, "B / 1   Back")
end

return Status
