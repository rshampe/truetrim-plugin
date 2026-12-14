local Settings = require 'app/settings'
local Events = require 'app/events/init'
local Intervals = require 'app/intervals'
local Client = require 'app/ttrs/client'
local Config = require 'app/ttrs/config'
local Manifest = require 'app/ttrs/manifest'
local Notifications = require 'app/ui/notifications/init'
local Utils = require 'app/utils'

---@class ConnectionRequest
---@field id string? A unique identifier for the connection request.
---@field status string? The status of the connection request, can be "pending", "approved", or "failed".
---@field code string? The code that the user needs to enter in their browser to approve the connection request.
---@field expiresIn number? The number of seconds until the connection request expires.
---@field message string? An optional message on failure
local ConnectionRequest = {}

local data = {}

setmetatable(ConnectionRequest, {
  __index = function(_, name)
    return data[name] or nil
  end,
})

local activeRequest = nil
local pollFailedCount = 0

local SCHEDULED_SYNC_LABEL_INTERVAL_NAME = 'connection_request.scheduled_sync_countdown'
local POLL_INTERVAL_NAME = 'connection_request.poll'
local MAX_POLL_FAILURES = 3

local function setConnectionRequest(newData)
  if Utils.deepEqual(data, newData) then return end

  local changed = {}

  for key, value in pairs(newData) do
    if not Utils.deepEqual(data[key], value) then
      changed[key] = true
    end
  end

  for key in pairs(data or {}) do
    if newData[key] == nil then
      changed[key] = true
    end
  end

  data = newData
  Events.OnConnectionRequestChanged:Dispatch(changed)
end

local function stopPolling()
  Intervals:Unsubscribe(POLL_INTERVAL_NAME)

  if activeRequest then
    local request = activeRequest
    activeRequest = nil
    request:Cancel()
  end

  pollFailedCount = 0
end

local function fail(message)
  stopPolling()
  setConnectionRequest({
    status = 'failed',
    message = message,
  })
end

local function claimConnectionRequest(id)
  activeRequest = Client.Post(Client.paths.connectionRequestClaim(id), nil, function(request)
    if activeRequest ~= request then return end
    activeRequest = nil

    if request.successful then
      local newData = request.data
      Settings.apiKey = newData.pluginKey
      Settings:Write()
      data = {}
      Events.OnContentRenderRequested:Dispatch()
      local holdoff = newData.initialSyncHoldoff or 0
      --DEBUG log('Holding off initial sync for ' .. holdoff .. ' seconds')
      Intervals:Unsubscribe(SCHEDULED_SYNC_LABEL_INTERVAL_NAME)
      if holdoff > 5 then
        Intervals:Subscribe(SCHEDULED_SYNC_LABEL_INTERVAL_NAME, 1, function()
          holdoff = holdoff - 1
          Events.OnInitialSyncHoldoffChanged:Dispatch(holdoff)
          if holdoff < 5 then
            Intervals:Unsubscribe(SCHEDULED_SYNC_LABEL_INTERVAL_NAME)
          end
        end)
      end
      Notifications.TTRS:Show({
        text = 'Successfully signed in to your TrueTrim.rs account! An initial sync will start shortly.'
      })

      Intervals:Defer(function()
        Intervals:Unsubscribe(SCHEDULED_SYNC_LABEL_INTERVAL_NAME)
        Manifest:Fetch()
      end, holdoff)
    elseif request.failed then
      fail()
    end
  end)
end

local function pollConnectionRequest(id)
  if activeRequest then return end

  activeRequest = Client.Get(Client.paths.connectionRequest(id), function(request)
    if activeRequest ~= request then return end
    activeRequest = nil

    if request.successful then
      pollFailedCount = 0
      local newData = request.data
      if newData.status ~= 'pending' then
        stopPolling()
      end
      if newData.status == 'approved' then
        claimConnectionRequest(id)
      end
      setConnectionRequest(newData)
    elseif request.failed then
      if request.responseCode == 404 then
        fail()
      else
        pollFailedCount = pollFailedCount + 1
        if pollFailedCount >= MAX_POLL_FAILURES then
          fail()
        end
      end
    end
  end)
end

---Create a new connection request.
function ConnectionRequest:Create()
  stopPolling()
  setConnectionRequest({ status = 'pending' })

  activeRequest = Client.Post(Client.paths.connectionRequests, { name = Settings.playerName() }, function(request)
    if activeRequest ~= request then return end
    activeRequest = nil

    if request.successful then
      local newData = request.data
      setConnectionRequest(newData)

      if newData.status == 'pending' then
        Intervals:Subscribe(POLL_INTERVAL_NAME, Config.connectionRequest.interval, function()
          pollConnectionRequest(newData.id)
        end)
      end
    elseif request.failed then
      local message = request.data and request.data.message
      fail(message)
      if message then
        Notifications.TTRS:Show({
          text = message,
        })
      end
    end
  end)
end


return ConnectionRequest
