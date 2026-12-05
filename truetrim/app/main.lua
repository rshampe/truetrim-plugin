require 'app/version'
require 'app/events/init'
local Settings = require 'app/settings'
local TTRS = require 'app/ttrs/init'
local ContentView = require 'app/ui/content_view'

local function main()
  --DEBUG log('Plugin initialized')
  Settings:Read()
  TTRS.Manifest:Init()
  TTRS.Config:Init()

  ContentView:Init()
end

return {
  main = main
}
