local Settings = require 'app/settings'
local Events = require 'app/events/init'
local ConnectionRequestView = require 'app/ui/connection_request_view'

local SettingsView = {
  parent = nil,
  view = nil,
}
local scheduledSyncLabel
local function destroyScheduledSyncLabel()
  if not scheduledSyncLabel then return end

  scheduledSyncLabel:Destroy()
  scheduledSyncLabel = nil
end

function SettingsView:Render()
  ConnectionRequestView:Reset()
  destroyScheduledSyncLabel()
  if self.view then self.view:Destroy() end
  if not self.parent then return end

  self.view = prettyui.SimpleView.new(self.parent, {
    categoryID = 'auto',
    width = self.parent.width,
    height = self.parent.height,
  })

  if Settings.apiKey then
    self.view:AddText('Connected')
    scheduledSyncLabel = self.view:AddText('')
  else
    ConnectionRequestView:Render(self.view)
  end
end

local function updateScheduledSyncLabel(seconds)
  if not scheduledSyncLabel then return end

  local remaining
  if seconds <= 5 then
    remaining = 'shortly'
  elseif seconds < 60 then
    remaining = 'in ' .. math.floor(seconds) .. ' sec'
  else
    local min = math.floor(seconds / 60)
    remaining = 'in ' .. min .. ' min'
  end

  scheduledSyncLabel.content = 'Sync scheduled ' .. remaining
end


local function render()
  SettingsView:Render()
end

function SettingsView:Init()
  ConnectionRequestView:Init()

  Event.SettingsLayerReady.Subscribe('settingsview', function(event)
    self.parent = event.component
    self:Render()
  end)

  Events.OnShutdown:Subscribe('settingsview', function()
    self:Destroy()
  end)

  Events.OnContentRenderRequested:Subscribe('settingsview', render)
  Events.OnManifestChanged:Subscribe('settingsview', render)
  Events.OnInitialSyncHoldoffChanged:Subscribe('settingsview', updateScheduledSyncLabel)
end

function SettingsView:Destroy()
  ConnectionRequestView:Destroy()
  Events:UnsubscribeAll('settingsview')
  Event.SettingsLayerReady.Unsubscribe('settingsview')

  destroyScheduledSyncLabel()
  if self.view then
    self.view:Destroy()
    self.view = nil
  end
end

return SettingsView
