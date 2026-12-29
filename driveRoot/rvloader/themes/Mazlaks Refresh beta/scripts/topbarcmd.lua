TOPBAR_CMD_SETTEXT      = 1
TOPBAR_CMD_DISABLEWHEEL = 2
TOPBAR_CMD_ENABLEWHEEL  = 3
TOPBAR_CMD_CONTROLLER_STATUS = 4

function topBarSetText(txt, hidePopups)
    local msg = {cmd = TOPBAR_CMD_SETTEXT, text = txt, hidePopups = hidePopups}
    Theme.sendMessage("TopBar", msg)
end

function topBarControllerStatus(enabled, fullscreen)
    Theme.sendMessage("TopBar", {cmd = TOPBAR_CMD_CONTROLLER_STATUS, enabled = enabled, fullscreen = fullscreen})
end

function topBarDisableWheel()
    local msg = {cmd = TOPBAR_CMD_DISABLEWHEEL}
    Theme.sendMessage("TopBar", msg)
end

function topBarEnableWheel()
    local msg = {cmd = TOPBAR_CMD_ENABLEWHEEL}
    Theme.sendMessage("TopBar", msg)
end