local Client = require 'app/ttrs/client'
local Events = require 'app/events/init'
local Settings = require 'app/settings'
local Notifications = require 'app/ui/notifications/init'
local Utils = require 'app/utils'
local json = require 'lib/json'

---@class Manifest
---@field loaded boolean Whether the manifest has been loaded from the TrueTrim.rs API.
---@field connectionRequestPollInterval number The interval in seconds at which the plugin should poll the TrueTrim.rs API for updates on the connection request status.
---@field connectionRequestExpirationDuration number The total duration in seconds that a connection request is valid before it expires.
---@field varbits number[] A list of varbit IDs that the plugin should monitor for changes and send to the TrueTrim.rs API. This varies depending on what lists the user is following on the TrueTrim.rs website.
local Manifest = {}

---These defaults shouldn't really be used as they'll be overwritten once the manifest is fetched from the TrueTrim.rs API.
local data = {
  loaded = false,
  connection_request_poll_interval = 10,
  connection_request_expiration_duration = 60 * 5,
  varbits = {},
}

local dataKeyMap = {
  loaded = 'loaded',
  user = 'user',
  connectionRequestPollInterval = 'connection_request_poll_interval',
  connectionRequestExpirationDuration = 'connection_request_expiration_duration',
  varbits = 'varbits',
}

setmetatable(Manifest, {
  __index = function(_, name)
    local key = dataKeyMap[name]
    return key and data[key] or nil
  end,
})

--- Fetches the plugin manifest from the TrueTrim.rs API.
---@param callback? fun(manifest: Manifest?)
function Manifest:Fetch(callback)
  Client:Get(Client.paths.manifest, function(request)
    if request.successful then
      local newData = json.decode(request.data)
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
