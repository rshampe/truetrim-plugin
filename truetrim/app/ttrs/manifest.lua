local Client = require 'app/ttrs/client'
local Events = require 'app/events/init'
local Settings = require 'app/settings'
local Notifications = require 'app/ui/notifications/init'
local Utils = require 'app/utils'

---@class User
---@field id string
---@field name string

---@class Manifest
---@field loaded boolean Whether the manifest has been loaded from the TrueTrim.rs API.
---@field user User? The signed in TrueTrim.rs user, or nil if the user is not signed in.
---@field connectionRequestPollInterval number The interval in seconds at which the plugin should poll the TrueTrim.rs API for updates on the connection request status.
---@field connectionRequestExpirationDuration number The total duration in seconds that a connection request is valid before it expires.
---@field varbits number[] A list of varbit IDs that the plugin should monitor for changes and send to the TrueTrim.rs API. This varies depending on what lists the user is following on the TrueTrim.rs website.
local Manifest = {}

---These defaults shouldn't really be used as they'll be overwritten once the manifest is fetched from the TrueTrim.rs API.
local data = {
  loaded = false,
  user = nil,
  connectionRequestPollInterval = 10,
  connectionRequestExpirationDuration = 60 * 5,
  varbits = {},
}

setmetatable(Manifest, {
  __index = function(_, name)
    return data[name] or nil
  end,
})

--- Fetches the plugin manifest from the TrueTrim.rs API.
---@param callback? fun(manifest: Manifest?)
function Manifest:Fetch(callback)
  Client.Get(Client.paths.manifest, function(request)
    if request.successful then
      local newData = request.data
      local changed = not Utils.deepEqual(data, newData)
      data = newData
      if data.loaded then
        if Settings.apiKey and not data.user then
          Settings.apiKey = nil
          Settings:Write()

          Notifications.TTRS:Show({
            text = 'You have been logged out. Please sign in again via the Plugins interface.',
          })
        end
      end
      log('Manifest fetched successfully.', #newData.varbits .. ' varbits loaded.')
      if changed then
        Events.OnManifestChanged:Dispatch()
      end
    end

    if callback then
      callback(request.successful and self or nil)
    end
  end)
end

return Manifest
