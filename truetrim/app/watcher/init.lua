local Events = require('app/events/init')
local Intervals = require('app/intervals')
local Client = require('app/ttrs/client')
local Manifest = require('app/ttrs/manifest')
local Config = require('app/ttrs/config')
local Time = require('app/ttrs/time')
local World = require 'app/world'
local Message = require('app/message')
local Notifications = require('app/ui/notifications/init')

---@class Watcher
local Watcher = {
  started = false,
}

local queue = {}
local syncBatch = nil
local currentInterval = nil

local function sendBatch(retries)
  if not Config.versionSupported then return end
  if not syncBatch then return end

  local batch = syncBatch
  --DEBUG log('Sending batch: ' .. require('app/json').encode(syncBatch))
  Client.Patch(Client.paths.sync, { varps = syncBatch }, function(response)
    if syncBatch ~= batch then return end

    if response.successful then
      syncBatch = nil
      local affected = response.data
      if affected and #affected > 0 then
        for _, change in ipairs(affected) do
          --DEBUG log('Received: ' .. require('app/json').encode(change))
          if change.notify then
            if change.completed then
              local itemIcon = change.iconItemId and { item = change.iconItemId } or nil
              Notifications.Completion:Show({
                text = change.name,
                icon = itemIcon
              })
            elseif change.quantity == 1 then
              local itemIcon = change.iconItemId and { item = change.iconItemId } or nil
              Notifications.Item:Show({
                text = change.name,
                icon = itemIcon
              })
            end
          end

          if change.progress then
            Message.write(change.name .. ': ' .. change.progress .. '/' .. change.total)
          end
        end
      end
    elseif retries > 0 then
      -- Exponential backoff for retry attempts
      local delay = ((Config.watcher.sendFailRetry - retries) + 1) * Config.watcher.sendFailRetryDelay
      Intervals:Defer(function()
        if syncBatch ~= batch then return end

        sendBatch(retries - 1)
      end, delay)
    else
      syncBatch = nil
    end
  end)
end

local function syncQueue()
  if syncBatch or #queue == 0 then return end

  syncBatch = queue
  queue = {}

  sendBatch(Config.watcher.sendFailRetry)
end

local function getPackedCoord()
  if Player.IsAvailable() then
    return Player.GetEntity().coordGrid:ToPacked()
  end
  return nil
end

local function varpChangeMask(varb, oldValue, newValue)
  local changeMask = oldValue ~ newValue
  if varb then
    local mask = varb.varBitMask
    if mask and mask ~= 0 then
      local shift = 0
      while (mask & 1) == 0 do
        mask = mask >> 1
        shift = shift + 1
      end
      return changeMask << shift
    end
  end

  return changeMask
end

local function handleVarTransmit(event)
  if event.var.typeName ~= 'VarPlayer' then return end
  local varb = event.var.isVarBit and event.var or nil
  local varp = event.var.baseVar or event.var

  if Manifest.varps[tostring(varp.id)] then
    local changeMask = varpChangeMask(varb, event.oldValue, event.newValue)

    local timestamp = Time:Now()
    local value = varp.value
    local coord = getPackedCoord()
    local data = {
      id = varp.id,
      value = value,
      coord = coord,
      changeMask = changeMask,
      timestamp = timestamp,
    }
    table.insert(queue, data)
  end
end

function Watcher:Start()
  if self.started then return end
  if not Config.loaded then return end
  if not Config.versionSupported then return end
  if not Manifest.loaded then return end
  if not Manifest.varps then return end
  if not World:SyncEnabled() then return end

  self.started = true
  currentInterval = Config.watcher.interval
  Event.VarTransmit.Subscribe('watcher', handleVarTransmit)
  Intervals:Subscribe('watcher', currentInterval, syncQueue)
  --DEBUG log('Watcher started, running at ' .. currentInterval .. ' seconds')
end

function Watcher:Stop()
  if not self.started then return end

  self.started = false
  Event.VarTransmit.Unsubscribe('watcher')
  Intervals:Unsubscribe('watcher')
  --DEBUG log('Watcher stopped')

  -- Discard any pending data in the queue and sync batch
  queue = {}
  syncBatch = nil
end

function Watcher:Init()
  Events.OnShutdown:Subscribe('watcher', function()
    self:Destroy()
  end)

  Events.OnManifestChanged:Subscribe('watcher', function()
    if Manifest.user then
      self:Start()
    else
      self:Stop()
    end
  end)

  Events.OnConfigChanged:Subscribe('watcher', function()
    if not Config.versionSupported or not World:SyncEnabled() then
      self:Stop()
      return
    end
    if not self.started then return end
    if currentInterval == Config.watcher.interval then return end

    --DEBUG log('Updating watcher interval from ' .. currentInterval .. ' to ' .. Config.watcher.interval)
    Intervals:Unsubscribe('watcher')
    currentInterval = Config.watcher.interval
    Intervals:Subscribe('watcher', currentInterval, syncQueue)
  end)
end

function Watcher:Destroy()
  Events:UnsubscribeAll('watcher')
  self:Stop()
end

return Watcher
