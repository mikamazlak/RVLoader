require 'scripts/enum'
require 'scripts/class'
require 'scripts/menuSystem'
require 'scripts/settingsMenu'

statusSettings = class(SettingsMenu)

local peripheralDetails = {
    other = "Not a memory card",
    lowSpeed = "Low speed (1.5 Mb/s)", fullSpeed = "Full speed (12 Mb/s)", highSpeed = "High speed (480 Mb/s)",
    standardCapacity = "Standard capacity", highCapacity = "High capacity",
    locked = "Locked", mounted = "Mounted"
}

local function describePeripheral(value)
    if type(value) == "table" then
        local size = value.megabits .. " Mbit"
        if value.blocks then size = value.blocks .. " blocks (" .. size .. ")" end
        return "Connected - " .. size
    end
    if value == "empty" then return "Empty" end
    if value == "busy" then return "Checking" end
    if value == "connected" then return "Connected" end
    if peripheralDetails[value] then return "Connected - " .. peripheralDetails[value] end
    return "Unavailable"
end

function statusSettings:init(font, lineHeight, columnWidth, sideMargin)
    SettingsMenu.init(self, font, lineHeight, columnWidth, sideMargin)
    self.lineHeight = lineHeight
end

function statusSettings:updatePeripherals()
    local now = Time.getms()
    if self.checkedAt and now - self.checkedAt < 1000 then return end
    local devices = Sys.getPeripheralStatus()
    self.peripheralLines = {
        "Card slot A: " .. describePeripheral(devices.slotA),
        "Card slot B: " .. describePeripheral(devices.slotB),
        "USB port 0: " .. describePeripheral(devices.usb0),
        "USB port 1: " .. describePeripheral(devices.usb1),
        "SD card: " .. describePeripheral(devices.sd)
    }
    self.checkedAt = now
end

function statusSettings:draw(onFocus)
    local lines = {}
    if Gcp.isV1() then
        table.insert(lines, "GC+1.0 detected")
    elseif Gcp.isV2() then
        table.insert(lines, "GC+2.0 detected")
    end
    if UAMP.isConnected() then
        table.insert(lines, "UAMP HUD detected")
    end
    if Time.available() then
        table.insert(lines, "MX-Chip detected")
    end
    if Sys.getPeripheralStatus then
        self:updatePeripherals()
        for _, line in ipairs(self.peripheralLines) do table.insert(lines, line) end
    end

    if PMS2.isConnected() then
        local chargeStatus = PMS2.getChargeStatus()
        local lite = PMS2.isLite()
        table.insert(lines, lite and "PMS Lite detected" or "PMS2 detected")

        if chargeStatus == PMS2.CHG_STAT_NOT_CHG then
            table.insert(lines, "Not charging")
        elseif chargeStatus == PMS2.CHG_STAT_PRE_CHG or chargeStatus == PMS2.CHG_STAT_FAST_CHG then
            table.insert(lines, "Charging")
        else
            table.insert(lines, "Charging complete")
        end
        table.insert(lines, string.format("Battery SOC: %.1f%%", PMS2.getSOC()))
        table.insert(lines, string.format("Battery voltage: %.0f mV", PMS2.getVCell()))
        if not lite then
            table.insert(lines, string.format("Battery current: %.0f mA", PMS2.getCurrent()))
        end
    end

    -- The read-only panel has no selection to scroll when every board is present.
    if #lines > 0 then
        self.menuSystem.lineHeight = math.min(self.lineHeight, Gfx.getCurScissorBox().height // #lines)
    end
    self.menuSystem:start(onFocus)
    for _, line in ipairs(lines) do self.menuSystem:printInfoLine(line) end
    self.menuSystem:finish()
end

function statusSettings:handleInputs(onFocus)
    local down = Pad.gendown(0)

    if down.BUTTON_B then
        handlingLeftColumn = true
        return
    end
end
