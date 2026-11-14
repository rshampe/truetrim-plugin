local libjson = require 'lib/json'

local function transformKeys(value, transform)
  if type(value) ~= 'table' then return value end

  local result = {}
  for k, v in pairs(value) do
    local key = type(k) == 'string' and transform(k) or k
    result[key] = transformKeys(v, transform)
  end
  return result
end

local function toSnake(str)
  return (str:gsub('%u', function(c)
    return '_' .. c:lower()
  end):gsub('^_', ''))
end

local function toCamel(str)
  return (str:gsub('_(%l)', string.upper))
end

local json = {}

function json.encode(...)
  return libjson.encode(...)
end

function json.decode(...)
  return libjson.decode(...)
end

---Encodes a Lua table into a JSON string with snake_case keys.
---@param value any
---@return string
function json.encodeSnakeCase(value)
  return libjson.encode(transformKeys(value, toSnake))
end

---Decodes a JSON string into a Lua table with camelCase keys.
---@param value any
---@return table
function json.decodeCamelCase(value)
  return transformKeys(libjson.decode(value), toCamel)
end

return json
