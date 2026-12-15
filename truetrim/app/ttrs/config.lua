local Client = require 'app/ttrs/client'
local Events = require 'app/events/init'
local Intervals = require 'app/intervals'
local Utils = require 'app/utils'
local Notifications = require 'app/ui/notifications/init'

---@class ConfigOptions
---@field interval number The interval in seconds at which the plugin should fetch the config from the TrueTrim.rs API.

---@class ConnectionRequestOptions
---@field interval number The interval in seconds at which the plugin should fetch the status of an active connection request from the TrueTrim.rs API.
---@field expiration number The number of seconds a connection request is valid before it expires.

---@class WatcherOptions
---@field interval number The interval in seconds at which the watcher should sync data.
---@field sendFailRetry number The number of times to retry sending a failed batch.
---@field sendFailRetryDelay number The delay in seconds between retry attempts.

---@class Config
---@field versionSupported boolean Whether the current plugin version is supported by the server.
---@field loaded boolean Whether the config has been loaded from the TrueTrim.rs API.
---@field minimumPluginVersion string The minimum plugin version required by the server.
---@field noSyncWorlds table A list of worlds to ignore for syncing.
---@field manifestVersion string The most recent manifest version.
---@field config ConfigOptions
---@field connectionRequest ConnectionRequestOptions
---@field watcher WatcherOptions
local Config = {
  versionSupported = false,
}

---These defaults shouldn't really be used as they'll be overwritten once the config is fetched from the TrueTrim.rs API.
local data = {
  loaded = false,
  noSyncWorlds = {},
  minimumPluginVersion = '1.1',
  manifestVersion = '',
  config = {
    interval = 60 * 5,
  },
  connectionRequest = {
    interval = 10,
    expiration = 60 * 5,
  },
  watcher = {
    interval = 1,
    sendFailRetry = 2,
    sendFailRetryDelay = 2.5,
  }
}

setmetatable(Config, {
  __index = function(_, name)
    return data[name] or nil
  end,
})

local startConfigPolling

local notifiedVersionUnsupported = false
local function updateSupportedVersion()
  Config.versionSupported = Utils.compareVersions(VERSION, Config.minimumPluginVersion) >= 0
  if Config.versionSupported then return end
  if notifiedVersionUnsupported then return end

  notifiedVersionUnsupported = true

  Notifications.TTRS:Show({
    text = 'Please update your True Trim plugin to continue syncing.'
  })
end

local function fetch()
  Client.Get(Client.paths.config, function(request)
    if request.successful and request.data.loaded then
      local newData = request.data
      if newData.loaded then
        local changed = not Utils.deepEqual(data, newData)
        local configIntervalChanged = Config.config.interval ~= newData.config.interval
        data = Utils.deepMerge(data, newData)
        updateSupportedVersion()
        if changed then
          if configIntervalChanged then
            startConfigPolling()
            --DEBUG log('Config interval changed to ' .. Config.config.interval)
          end
          Events.OnConfigChanged:Dispatch()
        end
      end
    end
  end)
end

startConfigPolling = function()
  Intervals:Unsubscribe('config')
  Intervals:Subscribe('config', Config.config.interval, fetch)
end

function Config:Init()
  fetch()
  startConfigPolling()
end


return Config
