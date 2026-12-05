local Presets = {}

---@class Notifications
---@field TTRS Notifications
---@field Completion Notifications
---@field Item Notifications

Presets.TTRS = {
  title = 'TrueTrim.rs',
  theme = 'ttrs',
  duration = 8,
  first = true,
  expediteAhead = true,
  icon = {
    sprite = Plugin.resources.images.ttrs56,
    size = 56,
    borderless = true
  },
}

Presets.Completion = {
  title = 'True Trim',
  subtitle = 'Task complete!',
  theme = 'ttrs',
  duration = 4,
  expediteAhead = true,
  icon = {
    sprite = Plugin.resources.images.ttrs56,
    size = 56,
    borderless = true
  },
}

Presets.Item = {
  title = 'True Trim',
  theme = 'ttrs',
  text = { center = true, middle = true },
  duration = 4,
  expediteAhead = true,
  icon = {
    sprite = Plugin.resources.images.ttrs56,
    size = 56,
    borderless = true
  },
}

return Presets
