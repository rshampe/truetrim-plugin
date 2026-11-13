local Settings = require 'app/settings'
local Intervals = require 'app/intervals'
local json = require 'lib/json'

---@class Client
local Client = {}

local USER_AGENT = 'TrueTrim-Plugin/' .. VERSION

---Creates a path helper function for a given template string with placeholders in the form of {id}
---which will be replaced with the corresponding arguments when the returned function is called.
---@param template string
---@return fun(...: any): string
local function route(template)
  local pattern = '{[^}]+}'

  return function(...)
    local args = {...}
    local i = 0

    return (template:gsub(pattern, function()
      i = i + 1
      assert(args[i] ~= nil, 'Missing route argument #' .. i)
      return tostring(args[i])
    end))
  end
end

--- HTTP request paths for the TrueTrim.rs API.
Client.paths = {
  manifest               = '/plugin/manifest',
  connectionRequests     = '/plugin/connection_requests',
  connectionRequest      = route('/plugin/connection_requests/{id}'),
  connectionRequestClaim = route('/plugin/connection_requests/{id}/claim'),
}

--- HTTP GET request to the TrueTrim.rs API, automatically adding the Authorization header if an API key is available.
---@param path string
---@param callback fun(request: HTTPRequest)
---@return HTTPRequest
function Client:Get(path, callback)
  local req = HTTPRequest.new(Plugin.urls.ttrs, path)
  req:AddHeader('Content-Type', 'application/json')
  req:AddHeader('User-Agent', USER_AGENT)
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
  req:AddHeader('User-Agent', USER_AGENT)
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
