local Events = require 'app/events/init'

---@class Intervals
local Intervals = {
  tick = 0,
}

---@class IntervalHandler
---@field ticks integer
---@field nextTick integer
---@field callback fun(tick: integer)

---@type table<string, IntervalHandler>
local handlers = {}

---@type table<integer, table<string, IntervalHandler>>
local scheduled = {}

local LOGIC_TICKS_PER_SECOND = 50
local deferredId = 0

---Returns the current time in seconds since the intervals system started.
---@return number
function Intervals:Seconds()
  return self.tick / LOGIC_TICKS_PER_SECOND
end

---Returns the current time in milliseconds since the intervals system started.
---@return number
function Intervals:Milliseconds()
  return self.tick * 1000 / LOGIC_TICKS_PER_SECOND
end

---Defers the execution of a callback by a specified number of seconds.
---@param callback fun() The function to be invoked after the delay.
---@param seconds? number The delay in seconds before the callback is invoked. Defaults to 0 (next logic tick).
---@return string The unique subscription name for the deferred callback, which can be used to unsubscribe if needed.
function Intervals:Defer(callback, seconds)
  deferredId = deferredId + 1
  local name = 'intervals_defer.' .. tostring(deferredId)
  self:Subscribe(name, seconds or 0, function()
    self:Unsubscribe(name)
    callback()
  end)
  return name
end


---Subscribes to an interval.
---@param name string Unique subscription name.
---@param seconds number Interval in seconds, rounded up to the next logic tick (50 Hz).
---@param callback fun(tick: integer) The function to be invoked at each interval.
function Intervals:Subscribe(name, seconds, callback)
  assert(not handlers[name], 'Interval "' .. name .. '" already exists')
  assert(seconds >= 0, 'Interval seconds must be greater than or equal to 0')

  local ticks = math.max(1, math.ceil(seconds * LOGIC_TICKS_PER_SECOND))

  local handler = {
    ticks = ticks,
    nextTick = self.tick + ticks,
    callback = callback,
  }

  handlers[name] = handler
  scheduled[handler.nextTick] = scheduled[handler.nextTick] or {}
  scheduled[handler.nextTick][name] = handler
end

---Unsubscribes an interval subscription by name.
---@param name string
function Intervals:Unsubscribe(name)
  local handler = handlers[name]
  if not handler then return end

  handlers[name] = nil

  local bucket = scheduled[handler.nextTick]
  if bucket then
    bucket[name] = nil
    if not next(bucket) then
      scheduled[handler.nextTick] = nil
    end
  end
end

Event.Logic.Subscribe('intervals', function(event)
  Intervals.tick = Intervals.tick + 1

  local bucket = scheduled[Intervals.tick]
  if not bucket then return end

  scheduled[Intervals.tick] = nil

  for name, handler in pairs(bucket) do
    -- The callback may have unsubscribed or replaced this handler.
    if handlers[name] == handler then
      handler.nextTick = Intervals.tick + handler.ticks

      -- Schedule before invoking, so Unsubscribe works inside callbacks.
      scheduled[handler.nextTick] = scheduled[handler.nextTick] or {}
      scheduled[handler.nextTick][name] = handler

      local success, err = pcall(handler.callback, Intervals.tick)
      if not success then
        log('Interval "' .. name .. '" failed: ' .. tostring(err))
      end
    end
  end
end)

Events.OnShutdown:Subscribe('intervals', function()
  Event.Logic.Unsubscribe('intervals')
end)

return Intervals
