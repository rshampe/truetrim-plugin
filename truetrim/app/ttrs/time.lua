local Client = require 'app/ttrs/client'
local Intervals = require 'app/intervals'

local Time = {}

local pluginStartTimestamp

function Time:Sync()
  local req = HTTPRequest.new(Plugin.urls.ttrs, Client.paths.time)
  req:AddHeader('Content-Type', 'text/plain')
  req:AddHeader('User-Agent', Client.USER_AGENT)
  req:Get(function(res)
    local pluginMilliseconds = Intervals:Milliseconds()
    if res.responseCode == 200 and res.data then
      local serverMilliseconds = tonumber(res.data)
      pluginStartTimestamp = serverMilliseconds - pluginMilliseconds
      --DEBUG log('Synced server time: ' .. self:Full())
    end
  end)

end

function Time:Now()
  if not pluginStartTimestamp then return nil end

  return pluginStartTimestamp + Intervals:Milliseconds()
end

function Time:Format(format)
  format = format or '%H:%M'
  local ms = self:Now()
  if not ms then return nil end

  local values = {
    H = string.format('%02d', (ms // 3600000) % 24),
    M = string.format('%02d', (ms // 60000) % 60),
    S = string.format('%02d', (ms // 1000) % 60),
    L = string.format('%03d', ms % 1000),
  }

  return (format:gsub('%%([HMSL])', values))
end

function Time:Short()
  return self:Format('%H:%M')
end

function Time:Long()
  return self:Format('%H:%M:%S')
end

function Time:Full()
  return self:Format('%H:%M:%S.%L')
end

return Time
