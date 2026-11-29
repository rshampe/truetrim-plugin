local Settings = require 'app/settings'
local Events = require 'app/events/init'
local ConnectionRequestView = require 'app/ui/connection_request_view'

local ContentView = {
  parent = nil,
  view = nil,
}

function ContentView:Render()
  ConnectionRequestView:Reset()
  if self.view then self.view:Destroy() end
  if not self.parent then return end

  self.view = prettyui.SimpleView.new(self.parent, {
    categoryID = 'auto',
    width = self.parent.width,
    height = self.parent.height,
  })

  self.view:AddTitle('TrueTrim')

  if Settings.apiKey then
    self.view:AddText('Connected')
  else
    ConnectionRequestView:Render(self.view)
  end
end


local function render()
  ContentView:Render()
end

function ContentView:Init()
  ConnectionRequestView:Init()

  Event.ContentLayerReady.Subscribe('contentview', function(event)
    self.parent = event.component
    self:Render()
  end)

  Events.OnShutdown:Subscribe('contentview', function()
    self:Destroy()
  end)

  Events.OnContentRenderRequested:Subscribe('contentview', render)
  Events.OnManifestChanged:Subscribe('contentview', render)
end

function ContentView:Destroy()
  ConnectionRequestView:Destroy()
  Events:UnsubscribeAll('contentview')
  Event.ContentLayerReady.Unsubscribe('contentview')

  if self.view then
    self.view:Destroy()
    self.view = nil
  end
end

return ContentView
