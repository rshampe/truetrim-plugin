
---@class TTRS
---@field Client Client
---@field Config Config
---@field Manifest Manifest
---@field ConnectionRequest ConnectionRequest
local TTRS = {
  Client            = require('app/ttrs/client'),
  Config            = require('app/ttrs/config'),
  Manifest          = require('app/ttrs/manifest'),
  ConnectionRequest = require('app/ttrs/connection_request'),
}

return TTRS
