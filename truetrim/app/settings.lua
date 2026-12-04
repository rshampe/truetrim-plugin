local Events = require 'app/events/init'

---@class Settings
---@field playerId string?
---@field playerName string?
---@field apiKey string?
local Settings = {}

---Generates a persistent setting key.
---@param name string The name of the setting.
---@param scope string? Optional scope for the setting, e.g. player ID.
---@return string
local function settingKey(name, scope)
  local key = 'truetrim_' .. name

  if scope then
    key = key .. '_' .. scope
  end

  return key
end

---Gets the player tracking ID if available, otherwise generates a name-based ID.
---Actual tracking ID is prefixed with "id_", name-based ID is prefixed with "name_".
---@return string
local function getPlayerId()
  if Plugin.HasPermission(PluginPermissions.trackingAccess) then
    local trackingId = Player.GetTrackingID()
    if trackingId then
      --DEBUG log('Plugin has trackingAccess permission, using tracking ID ' .. trackingId)
      return 'id_' .. trackingId
    end
  end

  local hex = Player.GetEntity().displayName:lower():gsub('.', function(c)
    return string.format('%02x', c:byte())
  end)
  --DEBUG log('Plugin does not have trackingAccess permission, using name based ID ' .. hex)
  return 'name_' .. hex
end

---Writes the current settings to the persistent database.
function Settings:Write()
  if self.playerId then
    if self.apiKey then
      PersistentDB:SetString(settingKey('api_key', self.playerId), self.apiKey)
    else
      PersistentDB:Delete(settingKey('api_key', self.playerId))
    end
  end
end

---Reads the plugin settings from the persistent database.
function Settings:Read()
  self.playerId = getPlayerId()
  self.playerName = Player.GetEntity().displayName

  self.apiKey = PersistentDB:GetString(settingKey('api_key', self.playerId))
end



local function handlePermissionChanged(permissionName, _enabled)
  if permissionName == 'trackingAccess' then
    local newPlayerId = getPlayerId()
    if newPlayerId ~= Settings.playerId then
      --DEBUG log('Player ID changed from ' .. tostring(Settings.playerId) .. ' to ' .. tostring(newPlayerId))
      Settings:Write()
      Settings:Read()
    end
  end
end

local function destroy()
  Settings:Write()

  Settings.apiKey = nil
  Settings.playerId = nil
  Settings.playerName = nil
end

Events.OnPermissionChanged:Subscribe('settings', handlePermissionChanged)
Events.OnShutdown:Subscribe('settings', destroy)

return Settings
