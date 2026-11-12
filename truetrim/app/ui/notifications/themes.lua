local rgba = require('app/ui/utils').rgba

---@alias NotificationTheme 'native'|'ttrs'

local Themes = {}

Themes.native = {
  border      = rgba(97, 74, 41),
  background  = id.Sprite.WINDOW_TEXTURE_1,
  title       = rgba(227, 173, 103),
  description = rgba(224, 217, 196),
}

Themes.ttrs = {
  border      = rgba(0, 122, 92),
  -- background  = rgba(14, 17, 16),
  -- background  = id.Sprite.RS3_HUD_WINDOW_CONTENT_TILE,
  background  = rgba(34, 34, 34),
  title       = rgba(0, 188, 140),
  description = rgba(224, 235, 230),
  icon = {
    background = id.Sprite.RS3_ICON_SLOT_INVENTION_TECH_TREE_1,
  },
}

return Themes
