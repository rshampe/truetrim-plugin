local Utils = {}

---Converts RGBA values to a Vector4 with components in the range [0, 1].
---@param r number Red (0-255)
---@param g number Green (0-255)
---@param b number Blue (0-255)
---@param a? number Alpha (0-1), defaults to 1
---@return Vector4
function Utils.rgba(r, g, b, a)
  return Vector4.new(r / 255, g / 255, b / 255, a or 1)
end

return Utils
