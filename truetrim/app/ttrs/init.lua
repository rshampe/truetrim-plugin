
---@class TTRS
---@field Client Client
---@field Manifest Manifest
---@field ConnectionRequest ConnectionRequest
local TTRS = {
  Client            = require('app/ttrs/client'),
  Manifest          = require('app/ttrs/manifest'),
  ConnectionRequest = require('app/ttrs/connection_request'),
}

return TTRS
