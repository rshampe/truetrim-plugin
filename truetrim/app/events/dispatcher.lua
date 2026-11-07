---@class Dispatcher
---@field handlers table<string, fun(...: unknown)>
---@field order string[]
local Dispatcher = {}
Dispatcher.__index = Dispatcher

---@return Dispatcher
function Dispatcher:new()
  return setmetatable({ handlers = {}, order = {} }, self)
end

---Subscribes a handler to the dispatcher.
---@param name string The unique name of the handler.
---@param handler fun(...: unknown) The function to be invoked when the event is dispatched.
function Dispatcher:Subscribe(name, handler)
  assert(not self.handlers[name], 'Handler with name "' .. name .. '" already exists')

  self.handlers[name] = handler
  table.insert(self.order, name)
end

---Unsubscribes a handler by name, or all handlers if name is omitted.
---@param name string? The unique name of the handler to unsubscribe.
function Dispatcher:Unsubscribe(name)
  if not name then
    self.handlers = {}
    self.order = {}
    return
  end

  self.handlers[name] = nil

  for i, n in ipairs(self.order) do
    if n == name then
      table.remove(self.order, i)
      break
    end
  end
end

---Invokes all handlers in subscription order with the provided arguments.
---@param ... unknown
function Dispatcher:Dispatch(...)
  local snapshot = {}

  for _, name in ipairs(self.order) do
    table.insert(snapshot, { name = name, handler = self.handlers[name] })
  end

  for _, entry in ipairs(snapshot) do
    local success, err = pcall(entry.handler, ...)
    if not success then
      log('Error in event handler "' .. entry.name .. '": ' .. tostring(err))
    end
  end
end

return Dispatcher
