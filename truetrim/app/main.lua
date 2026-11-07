-- ExecuteConsoleCommand('ppr truetrim')
-- ExecuteConsoleCommand('ppe truetrim httpAccess')
-- ExecuteConsoleCommand('ppe truetrim trackingAccess')

require 'app/events/init'
local Settings = require 'app/settings'

local function main()
  log('Plugin initialized')
  Settings:Read()
end

return {
  main = main
}
