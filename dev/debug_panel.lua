local Events = require 'app/events/init'

local DebugPanel = {}

local PANEL_WIDTH = 200
local PANEL_HEIGHT = 150

function DebugPanel:Show()
  ExecuteConsoleCommand('ppr truetrim')
  ExecuteConsoleCommand('ppe truetrim httpAccess')
  ExecuteConsoleCommand('ppe truetrim trackingAccess')
  local gameArea = ui.Interfaces:GetComponent(id.Component.TOPLEVEL_V2__GAME_AREA)

  local panel = prettyui.Panel.new(gameArea, {
    categoryID = "auto",
    width = PANEL_WIDTH,
    height = PANEL_HEIGHT,
    x = -PANEL_WIDTH / 2,
    y = -PANEL_HEIGHT / 2,
    xAnchor = 0.5,
    yAnchor = 0.5,
    backgroundAlpha = 0.55,
  })

  panel:AddSimpleButton('Reload', function()
      panel:Destroy()
      ExecuteConsoleCommand('prl truetrim')
    end, {
    width = panel.contentWidth - 14*2,
    height = 35,
  })

  Events.OnShutdown:Unsubscribe('debug')
  Events.OnShutdown:Subscribe('debug', function()
    panel:Destroy()
  end)
end

return DebugPanel
