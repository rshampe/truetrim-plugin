local Dispatcher = require 'app/events/dispatcher'

---@class Events
---@field OnShutdown ShutdownDispatcher
---@field OnPermissionChanged PermissionChangedDispatcher
---@field OnManifestChanged ManifestChangedDispatcher
---@field OnContentRenderRequested ContentRenderRequestedDispatcher
---@field OnConnectionRequestChanged ConnectionRequestChangedDispatcher
---@field OnInitialSyncHoldoffChanged InitialSyncHoldoffChangedDispatcher
local Events = {}

---@class ShutdownDispatcher : Dispatcher
---@field Subscribe fun(self, name: string, handler: fun())
---@field Dispatch fun(self)
Events.OnShutdown = Dispatcher:new()

---@class PermissionChangedDispatcher : Dispatcher
---@field Subscribe fun(self, name: string, handler: fun(permissionName: string, enabled: boolean))
---@field Dispatch fun(self, permissionName: string, enabled: boolean)
Events.OnPermissionChanged = Dispatcher:new()

---@class ConfigChangedDispatcher : Dispatcher
---@field Subscribe fun(self, name: string, handler: fun())
---@field Dispatch fun(self)
Events.OnConfigChanged = Dispatcher:new()

---@class ManifestChangedDispatcher : Dispatcher
---@field Subscribe fun(self, name: string, handler: fun())
---@field Dispatch fun(self)
Events.OnManifestChanged = Dispatcher:new()

---@class UserChangedDispatcher : Dispatcher
---@field Subscribe fun(self, name: string, handler: fun(user: table?, intentional: boolean?))
---@field Dispatch fun(self, user: table?, intentional: boolean?)
Events.OnUserChanged = Dispatcher:new()

---@class ContentRenderRequestedDispatcher : Dispatcher
---@field Subscribe fun(self, name: string, handler: fun())
---@field Dispatch fun(self)
Events.OnContentRenderRequested = Dispatcher:new()

---@class ConnectionRequestChangedDispatcher : Dispatcher
---@field Subscribe fun(self, name: string, handler: fun(changed: table))
---@field Dispatch fun(self, changed: table)
Events.OnConnectionRequestChanged = Dispatcher:new()

---@class InitialSyncHoldoffChangedDispatcher : Dispatcher
---@field Subscribe fun(self, name: string, handler: fun(holdoff: number))
---@field Dispatch fun(self, holdoff: number)
Events.OnInitialSyncHoldoffChanged = Dispatcher:new()


---Unsubscribes all dispatchers for the given name.
---@param name string
function Events:UnsubscribeAll(name)
  for _, dispatcher in pairs(self) do
    if getmetatable(dispatcher) == Dispatcher then
      dispatcher:Unsubscribe(name)
    end
  end
end

Event.OptionalPermissionChanged.Subscribe('truetrim', function(event)
  --DEBUG log('Permission changed: ' .. tostring(event.permissionName) .. ' = ' .. tostring(event.enabled))
  Events.OnPermissionChanged:Dispatch(event.permissionName, event.enabled)
end)

function PluginShutdown()
  --DEBUG log('Plugin shutdown')
  Event.OptionalPermissionChanged.Unsubscribe('truetrim')
  Events.OnShutdown:Dispatch()
end

return Events
