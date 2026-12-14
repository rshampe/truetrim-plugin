require 'app/version'
require 'app/events/init'
local Settings = require 'app/settings'
local Time = require 'app/ttrs/time'
local TTRS = require 'app/ttrs/init'
local SettingsView = require 'app/ui/settings_view'
local Synchronizer = require 'app/synchronizer/init'
local Watcher = require 'app/watcher/init'

local function main()
  --DEBUG log('Plugin initialized')
  Settings:Read()
  Time:Sync()
  Synchronizer:Init()
  Watcher:Init()

  TTRS.Manifest:Init()
  TTRS.Config:Init()

  SettingsView:Init()
end

return {
  main = main
}
