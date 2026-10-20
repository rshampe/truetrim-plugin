local Dispatcher = require 'app/events/dispatcher'

local Events = {
  OnShutdown = Dispatcher:new(),
  OnPermissionChanged = Dispatcher:new(),
}

Event.OptionalPermissionChanged.Subscribe('permissions', function(event)
  log('Permission changed: ' .. tostring(event.permissionName) .. ' = ' .. tostring(event.enabled))
  Events.OnPermissionChanged:Dispatch(event.permissionName, event.enabled)
end)

function PluginShutdown()
  log('Plugin shutdown')
  Event.OptionalPermissionChanged.Unsubscribe('permissions')
  Events.OnShutdown:Dispatch()
end

return Events
