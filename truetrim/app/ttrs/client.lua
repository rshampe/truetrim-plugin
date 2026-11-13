local Settings = require 'app/settings'
local Intervals = require 'app/intervals'
local json = require 'lib/json'

---@class Client
local Client = {}

--- HTTP request paths for the TrueTrim.rs API.
Client.paths = {
  manifest           = '/plugin/manifest',
}

--- HTTP GET request to the TrueTrim.rs API, automatically adding the Authorization header if an API key is available.
---@param path string
---@param callback fun(request: HTTPRequest)
---@return HTTPRequest
function Client:Get(path, callback)
  local req = HTTPRequest.new(Plugin.urls.ttrs, path)
  req:AddHeader('Content-Type', 'application/json')
  if Settings.apiKey and Settings.apiKey ~= '' then
    req:AddHeader('Authorization', 'Bearer ' .. Settings.apiKey)
  end
  req:Get(function(request)
    -- Temporary fix for nested HTTPRequest having a high chance of resulting in a full client crash. Once Jagex fixes this issue, we can remove the Defer
    Intervals:Defer(function()
      log('GET ' .. path .. ' response: ' .. request.responseCode)
      callback(request)
    end)
  end)
  return req
end

--- HTTP POST request to the TrueTrim.rs API, automatically adding the Authorization header if an API key is available.
---@param path string
---@param data any
---@param callback fun(request: HTTPRequest)
---@return HTTPRequest
function Client:Post(path, data, callback)
  local req = HTTPRequest.new(Plugin.urls.ttrs, path)
  req:AddHeader('Content-Type', 'application/json')
  if Settings.apiKey and Settings.apiKey ~= '' then
    req:AddHeader('Authorization', 'Bearer ' .. Settings.apiKey)
  end

  req:Post(json.encode(data), function(request)
    -- Temporary fix for nested HTTPRequest having a high chance of resulting in a full client crash. Once Jagex fixes this issue, we can remove the Defer
    Intervals:Defer(function()
      log('POST ' .. path .. ' response: ' .. request.responseCode)
      callback(request)
    end)
  end)
  return req
end


return Client
