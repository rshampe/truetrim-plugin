require 'app/version'
require 'app/events/init'
local Settings = require 'app/settings'
local TTRS = require 'app/ttrs/init'
local ContentView = require 'app/ui/content_view'

local function main()
  log('Plugin initialized')
  Settings:Read()
  TTRS.Manifest:Fetch()
  ContentView:Init()
end

return {
  main = main
}
