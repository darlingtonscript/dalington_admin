--[[
    Dalington Script
    Discord: https://discord.com/users/930243127812431873
    Please keep this credit in place.
]]

Config = {}

-- ═════════════════════════════ GENERAL (shared) ════════════════════════════
Config.Framework = 'auto'     -- 'auto' | 'esx' | 'qb' | 'qbox' | 'standalone'
Config.Notify    = 'auto'     -- 'auto' = framework notification, 'native' = GTA feed
Config.Debug     = false

Config.Command = 'admin'      -- /admin opens the menu (permission is checked on the server)
Config.OpenKey = 'F10'        -- default key, players can rebind it in Settings > Key Bindings. '' = none

-- quick-pick reasons shown as buttons under the kick / ban reason box
Config.Reasons = { 'Cheating', 'RDM / VDM', 'Exploiting a bug', 'Toxic behaviour', 'Trolling', 'Breaking server rules' }

Config.BanDurations = {
    { label = '1 hour',   hours = 1 },
    { label = '1 day',    hours = 24 },
    { label = '1 week',   hours = 168 },
    { label = '30 days',  hours = 720 },
    { label = 'Permanent', hours = 0 },
}

-- one-click vehicle buttons
Config.FavoriteVehicles = { 'adder', 'sultan', 'kuruma', 'buzzard2', 'bmx', 'sanchez', 'police', 'ambulance' }

-- teleport presets
Config.TeleportPresets = {
    { label = 'Legion Square',    coords = vec3(195.2, -934.2, 30.7) },
    { label = 'Mission Row PD',   coords = vec3(428.0, -984.0, 30.7) },
    { label = 'Pillbox Hospital', coords = vec3(298.0, -584.0, 43.3) },
    { label = 'Los Santos Airport', coords = vec3(-1037.0, -2737.0, 20.2) },
    { label = 'Sandy Shores',     coords = vec3(1853.0, 3686.0, 34.3) },
    { label = 'Paleto Bay',       coords = vec3(-448.0, 6013.0, 31.7) },
}

Config.Noclip = {
    speed = 1.0,            -- starting speed multiplier (scroll wheel changes it)
    hidePlayer = true,      -- invisible while flying on foot
}

-- Events fired on a target when an admin revives them, so your ambulance script can react.
-- Harmless if the event does not exist. A native revive always runs as well.
Config.ReviveEvents = { 'esx_ambulancejob:revive', 'hospital:client:Revive', 'qbx_medical:client:playerRevived' }

Config.ReplaceCurrentVehicle = false -- delete the vehicle you are driving when you spawn a new one

-- Optional client hook run after an admin vehicle spawns (keys, fuel...)
-- Config.OnVehicleSpawned = function(vehicle, plate) end
