local Settings = require 'app/settings'
local Events = require 'app/events/init'
local Client = require 'app/ttrs/client'
local Config = require 'app/ttrs/config'
local Notifications = require 'app/ui/notifications/init'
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

local signingOut = false
local function SignOut()
  if signingOut then return end
  signingOut = true

  local apiKey = Settings.apiKey
  Client.Delete(Client.paths.connection, function(request)
    signingOut = false

    if apiKey ~= Settings.apiKey then return end

    if request.successful then
      Events.OnUserChanged:Dispatch(nil, true)
    else
      Notifications.TTRS:Show({
        text = 'Failed to sign out. Please try again.'
      })
    end
  end)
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

  if Config.loaded and not Config.versionSupported then
    self.view:AddText(
      'Plugin update required. Synchronization is disabled.'
    )
  end

  if Settings.apiKey then
    self.view:AddText('You are signed in to your TrueTrim.rs account.')
    scheduledSyncLabel = self.view:AddText('')

    self.view:AddSimpleButton('Sign out', SignOut)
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
  Events.OnConfigChanged:Subscribe('settingsview', render)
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
