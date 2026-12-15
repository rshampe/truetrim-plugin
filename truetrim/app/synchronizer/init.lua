local Settings = require('app/settings')
local Events = require('app/events/init')
local Intervals = require('app/intervals')
local Client = require('app/ttrs/client')
local Manifest = require('app/ttrs/manifest')
local Time = require('app/ttrs/time')
local Config = require('app/ttrs/config')
local World = require 'app/world'

local Synchronizer = {}

local deferredSync = nil

local function collectVarps()
  if not next(Manifest.varps) then return {} end

  local varps = {}
  local missing = {}
  for id, val in pairs(Manifest.varps) do
    local varp = var.VarPlayer.FromID(tonumber(id, 10))
    local vtype = varp and varp.valueType
    if varp and (vtype == ValueType.INTEGER or vtype == ValueType.LONG) then
      local value = varp.value
      -- if value ~= nil then
      if value ~= nil and value ~= val then
        varps[id] = value
      end
    else
      table.insert(missing, id)
    end
  end

  return varps, missing
end

local function collectSkillExp()
  if (not Player.IsAvailable()) then return {} end

  local skillExp = {}
  for _name, id in pairs(getmetatable(SkillType).__index) do
    if type(id) == 'number' then
      skillExp[tostring(id)] = Player.GetXPUncapped(id)
    end
  end
  return skillExp
end

local function sync(attempt)
  if not Config.loaded then return end
  if not Config.versionSupported then return end
  if not Manifest.user then return end
  if not World:SyncEnabled() then return end

  if deferredSync then
    Intervals:Unsubscribe(deferredSync)
    deferredSync = nil
  end

  local timestamp = Time:Now()
  local varps, missing = collectVarps()

  local exp = collectSkillExp()
  local name = Settings.playerName()

  Client.Post(Client.paths.sync, {
    timestamp = timestamp,
    name = name,
    exp = exp,
    varps = varps,
    missing = missing
  }, function(request)
    if request.successful then
      --DEBUG log('Synchronized varps successfully')
    else
      attempt = attempt or 1
      local delay = math.min(attempt ^ 2, 300)
      log('Failed to synchronize varps ' .. request.responseCode .. '. Retrying in ' .. delay .. ' seconds (' .. attempt .. ')')
      deferredSync = Intervals:Defer(function()
        sync(attempt + 1)
      end, delay)
    end
  end)
end

function Synchronizer:Init()
  Events.OnManifestChanged:Subscribe('synchronizer', sync)
end

return Synchronizer
