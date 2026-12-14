local Settings = require 'app/settings'
local Events = require 'app/events/init'
local Intervals = require 'app/intervals'
local json = require 'app/json'

---@class Client
local Client = {
  USER_AGENT = 'TrueTrim-Plugin/' .. VERSION
}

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
  time                   = '/plugin/time',
  config                 = '/plugin/config',
  manifest               = '/plugin/manifest',
  connection             = '/plugin/connection',
  connectionRequests     = '/plugin/connection_requests',
  connectionRequest      = route('/plugin/connection_requests/{id}'),
  connectionRequestClaim = route('/plugin/connection_requests/{id}/claim'),
  sync                   = '/plugin/sync',
}

---@class ClientRequest: HTTPRequest
---@field raw HTTPRequest
---@field data any

---Wraps an HTTPRequest object, adding a `data` field for the decoded JSON response.
---@param request HTTPRequest
---@return ClientRequest
local function wrapRequest(request)
  return setmetatable({
    raw = request,
    data = nil,
  }, {
    __index = function(_, key)
      return request[key]
    end
  })
end

local function request(method, path, callback, data, headers)
  local req = HTTPRequest.new(Plugin.urls.ttrs, path)
  local wrapped = wrapRequest(req)
  req:AddHeader('Content-Type', 'application/json')
  req:AddHeader('User-Agent', Client.USER_AGENT)

  local apiKey = Settings.apiKey
  if apiKey and apiKey ~= '' then
    req:AddHeader('Authorization', 'Bearer ' .. apiKey)
  end

  for name, value in pairs(headers or {}) do
    req:AddHeader(name, value)
  end

  local function onResponse(response)
    -- Temporary fix for nested HTTPRequest having a high chance of resulting in a full client crash. Once Jagex fixes this issue, we can remove the Defer
    Intervals:Defer(function()
      if response.data and response.data ~= '' then
        local success, jsonData = pcall(json.decodeCamelCase, response.data)
        if success then
          wrapped.data = jsonData
        end
      end

      if response.responseCode == 401 and apiKey and apiKey == Settings.apiKey then
        Events.OnUserChanged:Dispatch(nil)
      end

      --DEBUG log(method .. ' ' .. path .. ' response: ' .. response.responseCode)
      callback(wrapped)
    end)
  end

  if method == 'GET' then
    req:Get(onResponse)
  else
    req:Post(json.encodeSnakeCase(data), onResponse)
  end

  return wrapped
end

--- HTTP GET request to the TrueTrim.rs API, automatically adding the Authorization header if an API key is available.
---@param path string
---@param callback fun(request: ClientRequest)
---@return ClientRequest
function Client.Get(path, callback)
  return request('GET', path, callback)
end

--- HTTP POST request to the TrueTrim.rs API, automatically adding the Authorization header if an API key is available.
---@param path string
---@param data any
---@param callback fun(request: ClientRequest)
---@return ClientRequest
function Client.Post(path, data, callback)
  return request('POST', path, callback, data)
end

--- HTTP PATCH request to the TrueTrim.rs API, automatically adding the Authorization header if an API key is available.
---@param path string
---@param data any
---@param callback fun(request: ClientRequest)
---@return ClientRequest
function Client.Patch(path, data, callback)
  return request('PATCH', path, callback, data, {
    ['X-HTTP-Method-Override'] = 'PATCH'
  })
end

--- HTTP DELETE request to the TrueTrim.rs API, automatically adding the Authorization header if an API key is available.
---@param path string
---@param callback fun(request: ClientRequest)
---@return ClientRequest
function Client.Delete(path, callback)
  return request('POST', path, callback, nil, {
    ['X-HTTP-Method-Override'] = 'DELETE'
  })
end



return Client
