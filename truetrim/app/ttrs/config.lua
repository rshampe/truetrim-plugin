local Client = require 'app/ttrs/client'
local Events = require 'app/events/init'
local Intervals = require 'app/intervals'
local Utils = require 'app/utils'

---@class ConfigOptions
---@field interval number The interval in seconds at which the plugin should fetch the config from the TrueTrim.rs API.

---@class ConnectionRequestOptions
---@field interval number The interval in seconds at which the plugin should fetch the status of an active connection request from the TrueTrim.rs API.
---@field expiration number The number of seconds a connection request is valid before it expires.

---@class Config
---@field loaded boolean Whether the config has been loaded from the TrueTrim.rs API.
---@field config ConfigOptions
---@field connectionRequest ConnectionRequestOptions
local Config = {}

local lastFetchAt

---These defaults shouldn't really be used as they'll be overwritten once the config is fetched from the TrueTrim.rs API.
local data = {
  loaded = false,
  config = {
    interval = 60 * 5,
  },
  connectionRequest = {
    interval = 10,
    expiration = 60 * 5,
  },
}

setmetatable(Config, {
  __index = function(_, name)
    return data[name] or nil
  end,
})

--- Fetches the plugin config from the TrueTrim.rs API.
function Config:Fetch()
  lastFetchAt = Intervals:Seconds()
  Client.Get(Client.paths.config, function(request)
    if request.successful then
      local newData = request.data
      local changed = not Utils.deepEqual(data, newData)
      if newData.loaded then
        data = newData
      end
      if changed then
        Events.OnConfigChanged:Dispatch()
      end
    end
  end)
end

function Config:Init()
  self:Fetch()
  Intervals:Subscribe('config', 5, function ()
    local time = Intervals:Seconds()

    if not lastFetchAt or (time - lastFetchAt >= Config.config.interval) then
      self:Fetch()
    end
  end)
end


return Config
