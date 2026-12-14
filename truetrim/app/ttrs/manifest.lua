local Client = require 'app/ttrs/client'
local Config = require 'app/ttrs/config'
local Events = require 'app/events/init'
local Intervals = require 'app/intervals'
local Settings = require 'app/settings'
local Notifications = require 'app/ui/notifications/init'
local Utils = require 'app/utils'

---@class User
---@field id string
---@field name string

---@class Manifest
---@field loaded boolean Whether the manifest has been loaded from the TrueTrim.rs API.
---@field version string The version of the manifest.
---@field user User? The signed in TrueTrim.rs user, or nil if the user is not signed in.
---@field varps table<string, number|boolean> A table of VarPlayer IDs and the value the server has for the current user, or true if no value is registered. This varies depending on what lists the user is following on the TrueTrim.rs website.
local Manifest = {}

---These defaults shouldn't really be used as they'll be overwritten once the manifest is fetched from the TrueTrim.rs API.
local data = {
  loaded = false,
  user = nil,
  version = '',
  varps = {},
}

setmetatable(Manifest, {
  __index = function(_, name)
    return data[name] or nil
  end,
})

--- Fetches the plugin manifest from the TrueTrim.rs API.
function Manifest:Fetch()
  local apiKey = Settings.apiKey
  Client.Get(Client.paths.manifest, function(request)
    if apiKey ~= Settings.apiKey then return end
    if request.successful then
      local newData = request.data
      local changed = not Utils.deepEqual(data, newData)
      if newData.loaded then
        data = newData
      end

      if changed then
        Events.OnManifestChanged:Dispatch()
      end
    end
  end)
end

function Manifest:Init()
  Events.OnConfigChanged:Subscribe('manifest', function()
    if Manifest.version ~= Config.manifestVersion then
      --DEBUG local json = require 'app/json'
      --DEBUG log('Manifest version changed from ' .. json.encode(Manifest.version) .. ' to ' .. json.encode(Config.manifestVersion))
      self:Fetch()
    end
  end)
  Events.OnUserChanged:Subscribe('manifest', function(user, intentional)
    if Settings.apiKey and not (user and user.id) then
      data.user = nil
      data.varps = {}

      Settings.apiKey = nil
      Settings:Write()

      Events.OnManifestChanged:Dispatch()

      Notifications.TTRS:Show({
        text = intentional
          and 'You have been signed out of your TrueTrim.rs account.'
          or "You have been signed out. Please sign in again via the plugin's Settings interface.",
      })

      Intervals:Defer(function()
        self:Fetch()
      end, 1)
    end
  end)
end

return Manifest
