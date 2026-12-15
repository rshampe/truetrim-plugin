local Config = require 'app/ttrs/config'

local World = {}

---Gets the current world number from the friends title component. Returns nil if it cannot be determined.
---@return number?
function World:Current()
  local title = ui.Interfaces:GetComponent(id.Component.FRIENDS2__FRIENDS_TITLE)
  local content = title and title.content
  return content and tonumber(content:match("%d+"))
end

---Checks if syncing is enabled for the current world.
---@return boolean
function World:SyncEnabled()

  if not Config.loaded then return false end

  local world = self:Current()
  if not world then
    log('Could not determine current world. Syncing will be disabled for this world.')
    return false
  end

  for _, excludedWorld in ipairs(Config.noSyncWorlds) do
    if world == excludedWorld then
      log('Syncing is disabled for world ' .. world)
      return false
    end
  end

  return true
end

return World
