---@class ProgressBarThreshold
---@field threshold number Progress at which this fill becomes fully opaque.
---@field fill integer Sprite ID.

---@class ProgressBarOptions
---@field progress? number Initial progress (0–1). Defaults to 0.
---@field width? number Width in pixels. Defaults to available width.
---@field height? number Height in pixels. Defaults to 8.
---@field marginTop? number Defaults to 6.
---@field marginBottom? number Defaults to 6.
---@field bg? integer Background sprite ID.
---@field fg? integer Fill sprite ID. Overrides threshold-based colors.
---@field thresholds? ProgressBarThreshold[] Custom fill thresholds, sorted ascending.

---@class ProgressBar
---@field progress number Current progress (0–1).
---@field width number
---@field height number
---@field marginTop number
---@field marginBottom number
---@field bg integer Custom background sprite ID.
---@field fg? integer Custom fill sprite ID.
---@field fills PrettyUI.Sprite[]
---@field thresholds ProgressBarThreshold[]
local ProgressBar = {}
ProgressBar.__index = ProgressBar

local PROGRESS_DEFAULT_HEIGHT = 8
local PROGRESS_DEFAULT_MARGIN_TOP = 6
local PROGRESS_DEFAULT_MARGIN_BOTTOM = 6
local PROGRESS_DEFAULT_BG = id.Sprite.QUEST_PROGRESS_BAR_BACKING_TILE
local PROGRESS_DEFAULT_FILL_THRESHOLDS = {
  { threshold = 0.05, fill = id.Sprite.QUEST_PROGRESS_BAR_RED_TILE },
  { threshold = 0.3,  fill = id.Sprite.QUEST_PROGRESS_BAR_YELLOW_TILE },
  { threshold = 0.65, fill = id.Sprite.QUEST_PROGRESS_BAR_GREEN_TILE },
  -- { threshold = 0.05, fill = id.Sprite.AIF_RESOURCES_PROGRESS_BAR_4 },
  -- { threshold = 0.3,  fill = id.Sprite.AIF_RESOURCES_PROGRESS_BAR_5 },
  -- { threshold = 0.65,  fill = id.Sprite.AIF_RESOURCES_PROGRESS_BAR_6 },
}

---Creates a new progress bar.
---@param parent PrettyUI.SimpleView
---@param opts? ProgressBarOptions
---@return ProgressBar
function ProgressBar.new(parent, opts)
  opts = opts or {}

  local self = setmetatable({}, ProgressBar)

  self.progress = 0
  self.fg = opts.fg
  self.bg = opts.bg or PROGRESS_DEFAULT_BG
  self.marginTop = opts.marginTop or PROGRESS_DEFAULT_MARGIN_TOP
  self.marginBottom = opts.marginBottom or PROGRESS_DEFAULT_MARGIN_BOTTOM

  local dummy = parent:AddText({
    text = '',
    height = opts.height or PROGRESS_DEFAULT_HEIGHT,
    width = opts.width,
    marginTop = self.marginTop,
    marginBottom = self.marginBottom,
  })

  self.width = dummy.width
  self.height = dummy.height

  parent:AddSprite(self.bg, {
    width = self.width,
    height = self.height,
    x = dummy.x,
    y = dummy.y,
  })

  self.thresholds = self.fg
    and { { threshold = 0, fill = self.fg } }
    or opts.thresholds
    or PROGRESS_DEFAULT_FILL_THRESHOLDS

  self.fills = {}
  for _, entry in ipairs(self.thresholds) do
    self.fills[#self.fills + 1] = parent:AddSprite(entry.fill, {
      width = self.width,
      height = self.height,
      x = dummy.x,
      y = dummy.y,
      alpha = 1,
    })
  end

  self:SetProgress(opts.progress or 0)

  return self
end

---Updates progress bar fill
---@param progress number Progress between 0 and 1.
function ProgressBar:SetProgress(progress)
  progress = math.max(0, math.min(1, progress))
  self.progress = progress

  local width = math.floor(self.width * progress)

  for i, sprite in ipairs(self.fills) do
    local threshold = self.thresholds[i].threshold
    local previous = self.thresholds[i - 1]

    local alpha = 1

    if previous then
      local start = previous.threshold
      alpha = math.max(0, math.min(1,
        (progress - start) / (threshold - start)
      ))
    end

    sprite.root:SetSize(width, self.height)
    sprite.root.alpha = alpha
  end
end

return ProgressBar
