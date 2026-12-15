local Utils = {}

---Compares two version strings (e.g., '1.10.2') and returns -1 if a < b, 1 if a > b, or 0 if they are equal.
---@param a string
---@param b string
---@return integer
function Utils.compareVersions(a, b)
  local function parse(version)
    local parts = {}
    for part in version:gmatch('%d+') do
      table.insert(parts, tonumber(part))
    end
    return parts
  end

  local av, bv = parse(a), parse(b)

  for i = 1, math.max(#av, #bv) do
    local x, y = av[i] or 0, bv[i] or 0
    if x ~= y then
      return x < y and -1 or 1
    end
  end

  return 0
end

---Creates a shallow copy of a table.
---@param tbl table
---@return table
function Utils.dup(tbl)
  local result = {}
  for key, value in pairs(tbl) do
    result[key] = value
  end
  return result
end

---Creates a new table by shallow merging two tables, with values from the second table overwriting those from the first.
---@param tbl1 table
---@param tbl2 table
---@return table
function Utils.merge(tbl1, tbl2)
  local result = Utils.dup(tbl1)
  for key, value in pairs(tbl2) do
    result[key] = value
  end
  return result
end

---Checks if a table has numeric keys, indicating it is array-like.
---@param tbl table
---@return boolean
function Utils.isArrayish(tbl)
  for key in pairs(tbl) do
    if type(key) == 'number' then
      return true
    end
  end
  return false
end

---Creates a new table by deep merging two tables, with nested tables being merged recursively. Array-like tables are replaced rather than merged.
---@param tbl1 table
---@param tbl2 table
---@return table
function Utils.deepMerge(tbl1, tbl2)
  if Utils.isArrayish(tbl1) or Utils.isArrayish(tbl2) then
    return Utils.dup(tbl2)
  end
  local result = Utils.dup(tbl1)
  for key, value in pairs(tbl2) do
    if type(value) == 'table' and type(result[key]) == 'table' then
      result[key] = Utils.deepMerge(result[key], value)
    else
      result[key] = value
    end
  end
  return result
end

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
