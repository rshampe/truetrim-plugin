local Events = require 'app/events/init'
local Intervals = require 'app/intervals'
local Notifications = require 'app/ui/notifications/init'
local Time = require 'app/ttrs/time'

local DebugPanel = {}

local PANEL_WIDTH = 200
local PANEL_HEIGHT = 60

local function button(panel, text, callback)
  local parent = panel.root
  local btn = panel:AddSimpleButton(text, callback, {
    width = panel.contentWidth - 14*2,
    height = 35,
  })
  local w = parent.width
  local h = btn.root.y + btn.root.height + 12 + 7
  parent:SetSize(w, h)
  parent:SetPos(
    -w / 2,
    -h/ 2
  )
end

function DebugPanel:Show()
  ExecuteConsoleCommand('ppr dev')
  ExecuteConsoleCommand('ppr truetrim')
  Intervals:Defer(function()
    ExecuteConsoleCommand('ppe dev httpAccess')
    ExecuteConsoleCommand('ppe truetrim httpAccess')
    ExecuteConsoleCommand('ppe truetrim trackingAccess')
  end, 0.5)
  Intervals:Defer(function()
    Time:Sync()
  end, 1)

  local gameArea = ui.Interfaces:GetComponent(id.Component.TOPLEVEL_V2__GAME_AREA)

  local panel = prettyui.Panel.new(gameArea, {
    categoryID = "auto",
    width = PANEL_WIDTH,
    height = PANEL_HEIGHT,
    x = -PANEL_WIDTH / 2,
    y = -PANEL_HEIGHT - 10,
    xAnchor = 0.75,
    yAnchor = 1,
    scrollable = false,
  })

  button(panel, 'Reload', function()
    panel:Destroy()
    ExecuteConsoleCommand('prl dev')
    ExecuteConsoleCommand('prl truetrim')
  end)

  button(panel, 'Reset', function()
    for n = 1, 8 do
      ExecuteConsoleCommand('!setvar MAH1_SAPPHIRE_ROCK_' .. n .. ' ' .. (n > 1 and '1' or '0'))
    end
  end)

  button(panel, 'Time', function()
    log('Current time: ' .. Time:Full())
  end)

  button(panel, 'Ripper pet', function()
    ExecuteConsoleCommand('!setvar RIPPER_DEMON_PET_UNLOCKED 0')
    ExecuteConsoleCommand('!give RIPPER_DEMON_PET_UNLOCK_OBJ')
  end)

  button(panel, 'Native notification', function()
    Notifications:Show({
      title = 'Collection Log Updated',
      text = { text = 'Nipper demon', center = true, middle = true },
      item = id.Obj.RIPPER_DEMON_PET_OBJ,
      duration = 5,
      -- expedite = true,
      -- replace = true,
    })
  end)

  button(panel, 'TTRS notification', function()
    Notifications.TTRS:Show({
      text = 'This is a notification! What happens if this text is really long and wraps to multiple lines? Will it still look good?',
      duration = 1,
    })
  end)

  Events.OnShutdown:Unsubscribe('debug')
  Events.OnShutdown:Subscribe('debug', function()
    panel:Destroy()
  end)
end

return DebugPanel
