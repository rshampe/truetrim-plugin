local Events = require 'app/events/init'
local Intervals = require 'app/intervals'
local Utils = require 'app/utils'
local Presets = require 'app/ui/notifications/presets'
local Themes = require 'app/ui/notifications/themes'
local rgba = require('app/ui/utils').rgba

---@class NotificationContent
---@field text string
---@field center? boolean Horizontal centering
---@field middle? boolean Vertical centering

---@class NotificationIcon
---@field sprite? number
---@field item? number
---@field quantity? number
---@field size? number
---@field width? number
---@field height? number
---@field rotation? number
---@field flipHorizontally? boolean
---@field flipVertically? boolean
---@field borderless? boolean

---@class NotificationOptions
---@field title? string|NotificationContent
---@field subtitle? string|NotificationContent
---@field text? string|NotificationContent
---@field icon? NotificationIcon
---@field sprite? number Short-hand for sprite icon, using default options
---@field item? number Short-hand for item icon, using default options
---@field theme? NotificationTheme
---@field duration? number Seconds displayed, excluding animations
---@field offsetX? number
---@field offsetY? number
---@field replace? boolean Clear the queue and replace the current notification
---@field first? boolean Queue the notification to be displayed first, before any others in the queue, but after the current notification if one is active
---@field expediteAhead? boolean Expedite the current and any notifications queued ahead of this one

---@class Notifications
---@field Show fun(self: Notifications, opts: NotificationOptions)
---@field Preset fun(self: Notifications, defaults: NotificationOptions): Notifications
---@field Clear fun(self: Notifications)
local Notifications = {}

---@class NotificationComponent
---@field component any
---@field opacity number

---@class ActiveNotification
---@field wrapper any
---@field components NotificationComponent[]
---@field flash any
---@field duration number
---@field offsetX number
---@field offsetY number
---@field targetY number
---@field positionY number
---@field repositionFrom number
---@field repositionElapsed number

---@type ActiveNotification?
local current = nil

local queue = {}

local PANEL_WIDTH = 300
local PANEL_PADDING = 7

local ICON_BOX_SIZE = 56
local ICON_SIZE = 34

local PANEL_X = nil
local PANEL_Y = 100
local DEFAULT_DURATION = 5

local ANIMATION_INTERVAL_NAME = 'notifications.animation'
local ANIMATION_INTERVAL = 0.05
local ENTER_DURATION = 1.0
local FLASH_DELAY = 0.05
local SLIDE_DURATION = 0.2
local EXIT_DURATION = 0.5
local SLIDE_DISTANCE = 10
local REPOSITION_DURATION = 0.25

---@type fun()
local showNext

local function easeOut(t)
  return 1 - (1 - t) ^ 3
end

local function easeIn(t)
  return t ^ 3
end


---Update the position to match the user's selected popup position, and adjust for any native popups that are currently displayed
local function updatePanelPosition()
  local popupArea = ui.Interfaces:GetComponent(id.Component.TOPLEVEL_V2__TASK_COMPLETE_WINDOW)
  local nativePopup = ui.Interfaces:GetComponent(id.Component.INFO_POPUP__BESPOKE_WINDOW)
  local offsetY = nativePopup and nativePopup.y + nativePopup.height + 10 or 54 -- 54 is the offset INFO_POPUP uses

  if popupArea then
    PANEL_X = popupArea.x
    PANEL_Y = popupArea.y + offsetY
  end
end

---Update the notification position data to dodge native popups
---@param notification ActiveNotification
---@param dt number
local function updateReposition(notification, dt)
  if notification.targetY ~= PANEL_Y then
    notification.repositionFrom = notification.positionY
    notification.targetY = PANEL_Y
    notification.repositionElapsed = 0
  end

  if notification.repositionElapsed < REPOSITION_DURATION then
    notification.repositionElapsed = math.min(
      REPOSITION_DURATION,
      notification.repositionElapsed + dt
    )

    local t = easeOut(notification.repositionElapsed / REPOSITION_DURATION)

    notification.positionY = notification.repositionFrom + (notification.targetY - notification.repositionFrom) * t
  end
end

---@param notification ActiveNotification
---@param phase 'enter'|'exit'
---@param elapsed number
local function animate(notification, phase, elapsed)
  local duration = phase == 'enter' and ENTER_DURATION or EXIT_DURATION
  local t = math.min(1, elapsed / duration)

  local alpha, offset

  if phase == 'enter' then
    local eased = easeOut(t)
    alpha = 0.7 + 0.3 * eased
    local slideT = math.min(1, elapsed / SLIDE_DURATION)
    offset = -SLIDE_DISTANCE * (1 - easeOut(slideT))
  else
    local eased = easeIn(t)
    alpha = 1 - eased
    offset = SLIDE_DISTANCE * eased
  end

  notification.wrapper:SetPos(
    (PANEL_X and PANEL_X or -notification.wrapper.width / 2) + notification.offsetX,
    math.floor(notification.positionY + offset + notification.offsetY),
    PANEL_X and 0 or 0.5, 0,
    0, 0
  )

  for _, entry in ipairs(notification.components) do
    entry.component.alpha = alpha * entry.opacity
  end

  if notification.flash then
    if phase == 'enter' then
      notification.flash.alpha = 1 - easeOut(math.min(1, math.max(0, (elapsed - FLASH_DELAY) / (ENTER_DURATION - FLASH_DELAY))))
    else
      notification.flash.alpha = 0
    end
  end
end

---Dismiss the current notification immediately
local function dismiss()
  Intervals:Unsubscribe(ANIMATION_INTERVAL_NAME)

  if current then
    current.wrapper:Destroy()
    current = nil
  end
end

local function startAnimation(notification)
  local elapsed = 0
  local phase = 'enter'

  animate(notification, phase, 0)

  Intervals:Subscribe(ANIMATION_INTERVAL_NAME, ANIMATION_INTERVAL, function()
    if current ~= notification then return end
    updatePanelPosition()
    updateReposition(notification, ANIMATION_INTERVAL)

    elapsed = elapsed + ANIMATION_INTERVAL

    if phase == 'enter' then
      animate(notification, phase, elapsed)

      if elapsed >= ENTER_DURATION then
        phase = 'shown'
        elapsed = 0
      end
    elseif phase == 'shown' then
      animate(notification, 'enter', ENTER_DURATION)

      if elapsed >= notification.duration then
        phase = 'exit'
        elapsed = 0
      end
    elseif phase == 'exit' then
      animate(notification, phase, elapsed)

      if elapsed >= EXIT_DURATION then
        dismiss()
        showNext()
      end
    end
  end)
end

---@class NotificationBackgroundOptions
---@field colour? Vector4
---@field sprite? number
---@field tiling? boolean

---Normalize a background value into a table with sprite, colour, and tiling fields
---@param background Vector4|number|NotificationBackgroundOptions|any
---@param defaults NotificationBackgroundOptions
---@return NotificationBackgroundOptions
local function normalizeBackground(background, defaults)
  local bg

  if type(background) == 'table' then
    bg = {}
    for k, v in pairs(background) do
      bg[k] = v
    end
  elseif type(background) == 'number' then
    bg = { sprite = background }
  else
    bg = { colour = background }
  end

  if defaults then
    if bg.sprite == nil and bg.colour == nil then
      bg.sprite = defaults.sprite
    end

    if bg.colour == nil then
      bg.colour = defaults.colour
    end

    if bg.tiling == nil then
      bg.tiling = defaults.tiling
    end
  end

  return bg
end

---@param parent ui.Layer
---@param x number
---@param y number
---@param width number
---@param height number
---@param background Vector4|number|NotificationBackgroundOptions|any
---@return ui.Sprite|ui.Rectangle
local function rectangle(parent, x, y, width, height, background, backgroundDefaults)
  local bg = normalizeBackground(background, backgroundDefaults)
  local rect

  if bg.sprite then
    rect = ui.Sprite.new(parent)
    rect.sprite = bg.sprite
    rect.isTiling = bg.tiling ~= false
  else
    rect = ui.Rectangle.new(parent)
    rect.colour = bg.colour
    rect.fill = true
  end

  rect:SetPos(x, y)
  rect:SetSize(width, height)

  return rect
end


---@param parent ui.Layer
---@param content string
---@param cursor {x: number, y: number}
---@param height number
---@param font number
---@param colour Vector4
---@param center? boolean Horizontal centering
---@param middle? boolean Vertical centering
---@return ui.Text
local function text(parent, content, cursor, height, font, colour, center, middle)
  local component = ui.Text.new(parent)
  component:SetPos(cursor.x, cursor.y)
  component:SetSize(
    parent.width - cursor.x - PANEL_PADDING,
    height
  )
  component.content = content:gsub('\n', '<br>')
  component.font = font
  component.colour = colour
  component.alignHorizontal = center and ui.AlignMode.CENTRE or ui.AlignMode.TOPLEFT
  component.alignVertical = middle and ui.AlignMode.CENTRE or ui.AlignMode.TOPLEFT

  cursor.y = cursor.y + height + 2
  return component
end

---@param parent ui.Layer
---@param opts NotificationOptions
---@return ui.Sprite|nil
local function createIcon(parent, opts)
  if not opts.icon and not opts.item and not opts.sprite then return nil end


  local icon = opts.icon or {}
  local iconSprite = icon.sprite or opts.sprite
  local iconItem = icon.item or opts.item

  local width = icon.width or icon.size or ICON_SIZE
  local height = icon.height or icon.size or ICON_SIZE

  local scale = math.min(1, ICON_BOX_SIZE / width, ICON_BOX_SIZE / height)

  local w = math.floor(width * scale)
  local h = math.floor(height * scale)

  local sprite = ui.Sprite.new(parent)
  sprite:SetSize(w, h)
  sprite:SetPos(
    PANEL_PADDING + (ICON_BOX_SIZE - w) / 2,
    parent.height - ICON_BOX_SIZE - PANEL_PADDING + (ICON_BOX_SIZE - h) / 2
  )

  sprite.rotationDegrees = icon.rotation or 0
  sprite.isFlippedHorizontally = icon.flipHorizontally or false
  sprite.isFlippedVertical = icon.flipVertically or false

  if iconItem then
    -- sprite:SetAssociatedObject(iconItem, icon.quantity or 1)
    sprite:SetAssociatedObject(iconItem)
    if icon.quantity then
      sprite.associatedObjectQuantityMode = ui.ObjectQuantityDisplayMode.ALWAYS
      sprite.associatedObjectQuantity = icon.quantity
    end
  elseif iconSprite then
    sprite.sprite = iconSprite
  end

  return sprite
end

---Displays the next queued notification, if none is currently active
showNext = function()
  if current or #queue == 0 then return end

  local components = {}

  local function add(component, opacity)
    table.insert(components, {
      component = component,
      opacity = opacity or 1,
    })
    return component
  end

  local area = ui.Interfaces:GetComponent(
    -- id.Component.TOPLEVEL_V2__GAME_AREA
    id.Component.TOPLEVEL_V2__GAMEPLAY_HUDS
  )

  if not area then return end

  local opts = table.remove(queue, 1)
  local offsetX = opts.offsetX or 0
  local offsetY = opts.offsetY or 0

  local cursor = {
    x = PANEL_PADDING,
    y = PANEL_PADDING,
  }
  local title = type(opts.title) == 'string' and { text = opts.title } or opts.title
  local subtitle = type(opts.subtitle) == 'string' and { text = opts.subtitle } or opts.subtitle
  local description = type(opts.text) == 'string' and { text = opts.text } or opts.text
  local hasIcon = opts.item ~= nil
    or opts.sprite ~= nil
    or (opts.icon and (opts.icon.item ~= nil or opts.icon.sprite ~= nil))
  local theme = Themes[opts.theme] or Themes.native

  updatePanelPosition()
  local wrapper = ui.Layer.new(area)
  wrapper:SetSize(
    PANEL_WIDTH,
    2 * PANEL_PADDING + ICON_BOX_SIZE + (title and (23 + 2) or 0) + (subtitle and (20 + 2) or 0)
  )
  wrapper:SetPos(
    (PANEL_X and PANEL_X or -wrapper.width / 2) + offsetX,
    PANEL_Y + offsetY,
    PANEL_X and 0 or 0.5,
    0, 0, 0
  )

  -- Border
  add(rectangle(
    wrapper, 0, 0, wrapper.width, wrapper.height,
    theme.border
  ))

  -- Background
  add(rectangle(
    wrapper, 2, 2, wrapper.width - 4, wrapper.height - 4,
    theme.background
  ))

  -- Title
  if title then
    add(text(
      wrapper,
      title.text,
      cursor,
      23,
      id.Font.CINZEL_13PT_BOLD,
      theme.title,
      title.center ~= false,
      title.middle ~= false
    ))
  end

  -- Subtitle
  if subtitle then
    add(text(
      wrapper,
      subtitle.text,
      cursor,
      20,
      id.Font.MUSEO_SANS_13PT_REGULAR,
      theme.description,
      subtitle.center ~= false,
      subtitle.middle ~= false
    ))
  end

  if hasIcon then
    if not (opts.icon and opts.icon.borderless) then
      add(rectangle(
        wrapper,
        PANEL_PADDING,
        wrapper.height - PANEL_PADDING - ICON_BOX_SIZE,
        ICON_BOX_SIZE,
        ICON_BOX_SIZE,
        theme.icon and theme.icon.background,
        {
          sprite = id.Sprite.RS3_INV_ICON_SLOT_LARGE,
          tiling = false,
        }
      ))
    end

    cursor.x = ICON_BOX_SIZE + 2 * PANEL_PADDING
    add(createIcon(wrapper, opts))
  end

  if description then
    add(text(
      wrapper,
      description.text,
      cursor,
      ICON_BOX_SIZE,
      id.Font.MUSEO_SANS_11PT_REGULAR_MULTILINE,
      theme.description,
      description.center == true,
      description.middle == true
    ))
  end

  -- White flash overlay
  local flash = rectangle(
    wrapper,
    0, 0,
    wrapper.width,
    wrapper.height,
    rgba(255, 255, 255)
  )
  flash.alpha = 1

  current = {
    wrapper = wrapper,
    components = components,
    flash = flash,
    duration = opts.duration or DEFAULT_DURATION,
    offsetX = offsetX,
    offsetY = offsetY,
    targetY = PANEL_Y,
    positionY = PANEL_Y,
    repositionFrom = PANEL_Y,
    repositionElapsed = REPOSITION_DURATION,
  }

  startAnimation(current)
end

---Queues a notification for display
---@param opts NotificationOptions
function Notifications:Show(opts)
  updatePanelPosition()
  if opts.replace then
    dismiss()
    queue = {}
  elseif opts.expediteAhead then
    if current then
      current.duration = math.min(current.duration, 0)
    end

    for _, queued in ipairs(queue) do
      queued.duration = math.min(queued.duration or DEFAULT_DURATION, 0)
    end
  end

  table.insert(queue, opts.first and 1 or #queue + 1, opts)
  showNext()
end

function Notifications:Preset(defaults)
  local preset = {}

  function preset:Show(opts)
    local merged = {}

    for k, v in pairs(defaults) do
      merged[k] = v
    end

    for k, v in pairs(opts or {}) do
      merged[k] = v
    end

    for _, field in ipairs({ 'title', 'subtitle', 'text' }) do
      if type(defaults[field]) == 'table' and type(opts[field]) == 'string' then
        merged[field] = Utils.merge(defaults[field], { text = opts[field] })
      end
    end

    Notifications:Show(merged)
  end

  return preset
end

---Dismisses the current notification and clears the queue.
function Notifications:Clear()
  dismiss()
  queue = {}
end

Events.OnShutdown:Subscribe('notifications', function()
  Notifications:Clear()
end)

for name, defaults in pairs(Presets) do
  assert(Notifications[name] == nil, 'Notification preset name conflict: ' .. name)
  Notifications[name] = Notifications:Preset(defaults)
end

return Notifications
