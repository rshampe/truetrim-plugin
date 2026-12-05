require 'app/version'
require 'app/events/init'
local Settings = require 'app/settings'
local TTRS = require 'app/ttrs/init'
local ContentView = require 'app/ui/content_view'
local Synchronizer = require 'app/synchronizer/init'
local Watcher = require 'app/watcher/init'

local function main()
  --DEBUG log('Plugin initialized')
  Settings:Read()
  Synchronizer:Init()
  Watcher:Init()

  TTRS.Manifest:Init()
  TTRS.Config:Init()

  ContentView:Init()
end

return {
  main = main
}
