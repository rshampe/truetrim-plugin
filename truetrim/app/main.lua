-- ExecuteConsoleCommand('ppr truetrim')
-- ExecuteConsoleCommand('ppe truetrim httpAccess')
-- ExecuteConsoleCommand('ppe truetrim trackingAccess')

require 'app/events/init'
local Settings = require 'app/settings'
local TTRS = require 'app/ttrs/init'

local function main()
  log('Plugin initialized')
  Settings:Read()
  TTRS.Manifest:Fetch()
end

return {
  main = main
}
