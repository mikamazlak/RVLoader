require 'scripts/enum'
require 'scripts/class'
require 'scripts/menuSystem'
require 'scripts/settingsMenu'
require 'scripts/topbarcmd'

local saveGold = Gfx.RGBA8(0xFF, 0xD1, 0x52)

loaderSettings = class(SettingsMenu)

function loaderSettings:init(font, lineHeight, columnWidth, sideMargin)
    SettingsMenu.init(self, font, lineHeight, columnWidth, sideMargin)

    local entries = {"selTheme", "selBackground", "selLoad"}
    if Theme.getGameLandingPages then
        self.gcLanding, self.wiiLanding = Theme.getGameLandingPages()
        self.curGcLanding, self.curWiiLanding = self.gcLanding, self.wiiLanding
        table.insert(entries, "gcLanding")
        table.insert(entries, "wiiLanding")
    end
    if Theme.getControllerPopups then
        self.controllerPopups = Theme.getControllerPopups()
        self.curControllerPopups = self.controllerPopups
        table.insert(entries, "controllerPopups")
    end
    table.insert(entries, "saveConfig")
    table.insert(entries, "bootPriiloader")
    table.insert(entries, "runInstaller")
    self.selectionEmu = enum(entries)
    self.selected = self.selectionEmu[1]

    self.availThemes = Theme.getThemes()
    self.curTheme = Theme.getLoadedTheme()
    self.curThemeId = 1

    self.availBackgrounds = Theme.getBackgrounds()
    self.curBackground = Theme.getLoadedBackground()
    self.curBackgroundId = 1

    self.wiiLoadScreen = Theme.getWiiLoadingScreen()
    self.curWiiLoadScreen = self.wiiLoadScreen

    for i = 1, #self.availThemes do
        Sys.debug("Theme: " .. self.availThemes[i] .. "\n")
        if self.availThemes[i] == self.curTheme then
            self.curThemeId = i
        end
    end

    if self.curBackground == "None" then
        self.curBackgroundId = 0
    else
        for i = 1, #self.availBackgrounds do
            Sys.debug("Background: " .. self.availBackgrounds[i] .. "\n")
            if self.availBackgrounds[i] == self.curBackground then
                self.curBackgroundId = i
            end
        end
    end

    if #self.availBackgrounds == 0 then
        self.curBackgroundId = 0
    end
    self.curBackground = self.availBackgrounds[self.curBackgroundId] or "None"
end

function loaderSettings:draw(onFocus)
    self.menuSystem:start(onFocus)
    self.menuSystem:printLine("Selected theme:", self.selected.id)
    self.menuSystem:printLineValue(self.availThemes[self.curThemeId], self.availThemes[self.curThemeId] ~= self.curTheme)
    self.menuSystem:printLine("Background image:", self.selected.id)
    if self.curBackgroundId == 0 then
        self.menuSystem:printLineValue("None", "None" ~= self.curBackground)
    else
        self.menuSystem:printLineValue(self.availBackgrounds[self.curBackgroundId], self.availBackgrounds[self.curBackgroundId] ~= self.curBackground)
    end
    self.menuSystem:printLine("Wii game loading screen", self.selected.id)
    if self.curWiiLoadScreen == 0 then
        self.menuSystem:printLineValue("Default (verbose)", self.curWiiLoadScreen ~= self.wiiLoadScreen)
    elseif self.curWiiLoadScreen == 1 then
        self.menuSystem:printLineValue("Spinning Disc", self.curWiiLoadScreen ~= self.wiiLoadScreen)
    end
    if Theme.getGameLandingPages then
        self.menuSystem:printLine("GameCube landing page", self.selected.id)
        self.menuSystem:printLineValue(self.curGcLanding and "On" or "Off", self.curGcLanding ~= self.gcLanding)
        self.menuSystem:printLine("Wii landing page", self.selected.id)
        self.menuSystem:printLineValue(self.curWiiLanding and "On" or "Off", self.curWiiLanding ~= self.wiiLanding)
    end
    if Theme.getControllerPopups then
        local value = self.curControllerPopups and "On" or "Off"
        if self.curControllerPopups ~= self.controllerPopups then value = value .. " (unsaved)" end
        self.menuSystem:printLine("Controller popups", self.selected.id)
        self.menuSystem:printLineValue(value, false)
    end
    self.menuSystem:printLine("Save config", self.selected.id, false, saveGold)
    if self.saveFailed then
        self.menuSystem:printLineValue("Save failed - A to retry", true)
    end
    self.menuSystem:printLine("Boot priiloader", self.selected.id)
    self.menuSystem:printLine("Run installer", self.selected.id)
    self.menuSystem:finish()
end

function loaderSettings:saveConfig()
    local theme = self.availThemes[self.curThemeId]
    local background = self.availBackgrounds[self.curBackgroundId] or "None"
    local reboot = theme ~= self.curTheme or background ~= self.curBackground
    local landingChanged = self.curGcLanding ~= self.gcLanding or self.curWiiLanding ~= self.wiiLanding
    local popupsChanged = self.curControllerPopups ~= self.controllerPopups
    self.saveFailed = false
    if not (reboot or landingChanged or popupsChanged or self.curWiiLoadScreen ~= self.wiiLoadScreen) then return end

    if Theme.saveLoaderConfig then
        self.saveFailed = not Theme.saveLoaderConfig({
            theme = theme, background = background, wiiLoadScreen = self.curWiiLoadScreen,
            gcLanding = self.curGcLanding, wiiLanding = self.curWiiLanding,
            controllerPopups = self.curControllerPopups
        })
        if self.saveFailed then return end
    else
        -- Older executables expose only the individual setters.
        if landingChanged and not Theme.setGameLandingPages(self.curGcLanding, self.curWiiLanding) then
            self.saveFailed = true
            return
        end
        if popupsChanged and not Theme.setControllerPopups(self.curControllerPopups) then
            self.saveFailed = true
            return
        end
        if theme ~= self.curTheme then Theme.setTheme(theme) end
        if background ~= self.curBackground then Theme.setBackground(background) end
        if self.curWiiLoadScreen ~= self.wiiLoadScreen then Theme.setWiiLoadingScreen(self.curWiiLoadScreen) end
    end

    self.gcLanding, self.wiiLanding = self.curGcLanding, self.curWiiLanding
    self.wiiLoadScreen = self.curWiiLoadScreen
    if popupsChanged then
        self.controllerPopups = self.curControllerPopups
        topBarControllerStatus(self.controllerPopups, false)
    end
    if reboot then Sys.reboot() end
end

function loaderSettings:handleInputs(onFocus)
    local down = Pad.gendown(0)
    local curId = self.selected.id

    if down.BUTTON_B then
        handlingLeftColumn = true
        return
    end

    if down.BUTTON_DOWN and curId < self.selectionEmu.size then
        curId = curId + 1
    end

    if down.BUTTON_UP and curId > 1 then
        curId = curId - 1
    end

    local toggle = down.BUTTON_A or down.BUTTON_RIGHT or down.BUTTON_LEFT
    if toggle and self.selected == self.selectionEmu.gcLanding then
        self.curGcLanding = not self.curGcLanding
    elseif toggle and self.selected == self.selectionEmu.wiiLanding then
        self.curWiiLanding = not self.curWiiLanding
    elseif toggle and self.selected == self.selectionEmu.controllerPopups then
        self.curControllerPopups = not self.curControllerPopups
        self.saveFailed = false
    elseif down.BUTTON_A then
        if self.selected == self.selectionEmu.selLoad then
            if self.curWiiLoadScreen == 0 then
                self.curWiiLoadScreen = 1
            elseif self.curWiiLoadScreen == 1 then
                self.curWiiLoadScreen = 0
            end
        elseif self.selected == self.selectionEmu.saveConfig then
            self:saveConfig()
        elseif self.selected == self.selectionEmu.bootPriiloader then
            Sys.bootPriiloader()
        elseif self.selected == self.selectionEmu.runInstaller then
            Sys.bootInstaller()
        end
    elseif down.BUTTON_RIGHT then
        if self.selected == self.selectionEmu.selTheme then
            self.curThemeId = self.curThemeId + 1
            if self.curThemeId > #self.availThemes then
                self.curThemeId = 1
            end
        elseif self.selected == self.selectionEmu.selBackground then
            self.curBackgroundId = self.curBackgroundId + 1
            if self.curBackgroundId > #self.availBackgrounds then
                self.curBackgroundId = 0
            end
        elseif self.selected == self.selectionEmu.selLoad then
            if self.curWiiLoadScreen == 0 then
                self.curWiiLoadScreen = 1
            elseif self.curWiiLoadScreen == 1 then
                self.curWiiLoadScreen = 0
            end
        end
    elseif down.BUTTON_LEFT then
        if self.selected == self.selectionEmu.selTheme then
            self.curThemeId = self.curThemeId - 1
            if self.curThemeId < 1 then
                self.curThemeId = #self.availThemes
            end
        elseif self.selected == self.selectionEmu.selBackground then
            self.curBackgroundId = self.curBackgroundId - 1
            if self.curBackgroundId < 0 then
                self.curBackgroundId = #self.availBackgrounds
            end
        elseif self.selected == self.selectionEmu.selLoad then
            if self.curWiiLoadScreen == 0 then
                self.curWiiLoadScreen = 1
            elseif self.curWiiLoadScreen == 1 then
                self.curWiiLoadScreen = 0
            end
        end
    end

    self.selected = self.selectionEmu[curId]
end
