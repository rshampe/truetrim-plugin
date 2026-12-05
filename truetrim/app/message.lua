local Message = {}

--- Writes a message to the chat box, if we have permission
---@param text string
---@param color? string Optional hex color code
function Message.write(text, color)
  if not text then return end
  if not Plugin.HasPermission(PluginPermissions.chatAccess) then return end

  if color then
    text = '<col=' .. color .. '>' .. text .. '</col>'
  end

  Chat.AddMessage(text)
end

return Message
