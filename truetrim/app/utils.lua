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

return Utils
