local Utils = {}

---Recursively compares two values for equality.
---@param a unknown
---@param b unknown
---@return boolean
function Utils.deepEqual(a, b)
  if type(a) ~= type(b) then return false end
  if type(a) ~= 'table' then return a == b end

  for k, v in pairs(a) do
    if not Utils.deepEqual(v, b[k]) then return false end
  end

  for k in pairs(b) do
    if a[k] == nil then return false end
  end

  return true
end

---Inverts the keys and values of a table.
---@param tbl table
---@return table
function Utils.invert(tbl)
  local result = {}
  for key, value in pairs(tbl) do
    result[value] = key
  end
  return result
end


return Utils
