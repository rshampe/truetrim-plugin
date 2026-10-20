local Dispatcher = {}
Dispatcher.__index = Dispatcher

function Dispatcher:new()
  return setmetatable({ handlers = {}, order = {} }, self)
end

function Dispatcher:Subscribe(name, callback)
  assert(not self.handlers[name], 'Handler with name "' .. name .. '" already exists')

  self.handlers[name] = callback
  table.insert(self.order, name)
end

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
