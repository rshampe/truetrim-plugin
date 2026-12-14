
local Events = require 'app/events/init'
local Config = require 'app/ttrs/config'
local ConnectionRequest = require 'app/ttrs/connection_request'
local ProgressBar = require 'app/ui/progress_bar'

local ConnectionRequestView = {}

---@type ProgressBar?
local progressBar = nil

function ConnectionRequestView:Render(view)
  self:Reset()

  local request = ConnectionRequest
  local status = request and request.status

  if status then
    if status ~= 'pending' then
      view:AddText('Sign-in ' .. status)

      if request.message then
        view:AddText(request.message)
      end
    else
      local label = view:AddText({
        text = 'Sign-in code:',
      })

      if request.code then
        view:AddText({
          text = request.code,
          font = id.Font.MUSEO_SANS_24PT_REGULAR,
          alignHorizontal = ui.AlignMode.BOTTOMRIGHT,
          inline = true,
          width = 75,
          height = 24,
          x = label.x + label.width - 75 - 2,
          y = label.y + label.height / 2 - 12,
        })
      else
        view:AddSpinner({
          size = 24,
          inline = true,
          x = label.x + label.width - 24,
          y = label.y + label.height / 2 - 12,
        })
      end

      if request.expiresIn then
        progressBar = ProgressBar.new(view, {
          progress = request.expiresIn / Config.connectionRequest.expiration,
          step = -0.1 / Config.connectionRequest.expiration,
          interval = 0.1,
        })
      end

      if request.code then
        view:AddText('Sign in to TrueTrim.rs in your browser and approve the sign-in request using the code above.')
      end
    end
  else
    view:AddText('You are not signed in.')
  end

  if not request or (status ~= 'pending' and status ~= 'approved') then
    view:AddSimpleButton('Sign in to TrueTrim.rs', function()
      ConnectionRequest:Create()
    end)
    view:AddText('This plugin currently requires a TrueTrim.rs account.')
  end
end

local function handleConnectionRequestChanged(changed)
  if changed.id or changed.status or changed.code or changed.message then
    Events.OnContentRenderRequested:Dispatch()
  elseif changed.expiresIn then
    if progressBar then
      progressBar:SetProgress(
        ConnectionRequest.expiresIn /
        Config.connectionRequest.expiration
      )
    else
      Events.OnContentRenderRequested:Dispatch()
    end
  end
end

function ConnectionRequestView:Init()
  Events.OnConnectionRequestChanged:Subscribe('connection_request_view', handleConnectionRequestChanged)
end

function ConnectionRequestView:Reset()
  if progressBar then
    progressBar:Destroy()
    progressBar = nil
  end
end

function ConnectionRequestView:Destroy()
  self:Reset()
  Events:UnsubscribeAll('connection_request_view')
end

return ConnectionRequestView
