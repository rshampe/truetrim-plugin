require 'app/version'
require 'app/events/init'
local Settings = require 'app/settings'
local TTRS = require 'app/ttrs/init'
local ContentView = require 'app/ui/content_view'

local function main()
  --DEBUG log('Plugin initialized')
  Settings:Read()
  TTRS.Config:Init()
  TTRS.Manifest:Init()

  ContentView:Init()
end

return {
  main = main
}
