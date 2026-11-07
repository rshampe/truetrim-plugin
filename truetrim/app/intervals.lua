---@class Intervals
local Intervals = {}

---@class IntervalHandler
---@field ticks integer
---@field nextTick integer
---@field callback fun()

---@type table<string, IntervalHandler>
local handlers = {}
local intervalTick = 0

local LOGIC_TICKS_PER_SECOND = 50
local INTERVAL_TICKS_PER_SECOND = 5

assert(
  LOGIC_TICKS_PER_SECOND % INTERVAL_TICKS_PER_SECOND == 0,
  'Interval frequency must be aligned with logic ticks.'
)

local INTERVAL_NTH_LOGIC_TICK = LOGIC_TICKS_PER_SECOND / INTERVAL_TICKS_PER_SECOND

---Subscribes to an interval. The callback is invoked approximately every `seconds` seconds, rounded up to the next interval tick.
---@param name string The unique name of the interval subscription.
---@param seconds number The interval in seconds at which the callback should be called.
---@param callback fun() The function to invoked at each interval.
function Intervals:Subscribe(name, seconds, callback)
  assert(not handlers[name], 'Interval "' .. name .. '" already exists')
  assert(seconds > 0, 'Interval seconds must be greater than 0')

  local ticks = math.max(1, math.ceil(seconds * INTERVAL_TICKS_PER_SECOND))
  handlers[name] = {
    ticks = ticks,
    nextTick = intervalTick + ticks,
    callback = callback,
  }
end

---Unsubscribes an interval subscription by name.
---@param name string
function Intervals:Unsubscribe(name)
  handlers[name] = nil
end

Event.Logic.Subscribe('intervals', function(event)
  if event.logicTick % INTERVAL_NTH_LOGIC_TICK ~= 0 then return end
  intervalTick = intervalTick + 1

  for name, handler in pairs(handlers) do
    if intervalTick >= handler.nextTick then
      handler.nextTick = intervalTick + handler.ticks

      local success, err = pcall(handler.callback)
      if not success then
        log('Interval "' .. name .. '" failed: ' .. tostring(err))
      end
    end
  end
end)

return Intervals
