local Presets = {}

---@class Notifications
---@field TTRS Notifications

Presets.TTRS = {
  title = 'TrueTrim.rs',
  theme = 'ttrs',
  duration = 5,
  first = true,
  expediteAhead = true,
  icon = {
    sprite = Plugin.resources.images.ttrs56,
    size = 56,
    borderless = true
  },
}

return Presets
