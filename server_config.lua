--[[
    Dalington Script
    Discord: https://discord.com/users/930243127812431873
    Please keep this credit in place.
]]

-- ═════════════════════ SERVER-ONLY CONFIG (never sent to players) ══════════
-- PERMISSION LEVELS:  0 = player   1 = mod   2 = admin   3 = superadmin
--
-- A player's level is the HIGHEST of these three sources:
--   1) Config.Admins (below)
--   2) ACE permissions:
--         add_ace group.admin dalington_admin.admin allow
--         add_principal identifier.license:xxxxxxxxxxxxxxxxxxxxxxxx group.admin
--      (dalington_admin.mod / dalington_admin.admin / dalington_admin.superadmin)
--   3) Your framework's own groups (ESX: mod/admin/superadmin, QBCore/Qbox: mod/admin/god)

Config.Levels = { user = 0, mod = 1, admin = 2, superadmin = 3 }

-- easiest option: list identifiers here (any identifier type works)
Config.Admins = {
    -- ['license:0123456789abcdef0123456789abcdef01234567'] = 'superadmin',
    -- ['discord:123456789012345678']                       = 'admin',
}

Config.UseAce = true

Config.FrameworkGroups = {
    mod = 1, moderator = 1,
    admin = 2,
    superadmin = 3, god = 3, owner = 3,
}

Config.OpenLevel = 1       -- minimum level to open the menu

-- minimum level for every action
Config.Actions = {
    -- self
    noclip = 1, godmode = 1, invisible = 1, heal = 1, armor = 1, nametags = 1, coords = 1,
    tpwaypoint = 1, tpcoords = 1,
    -- players
    spectate = 1, gotoplayer = 1, bring = 1, freeze = 2, revive = 1, message = 1, kick = 1,
    ban = 2, unban = 2, banlist = 2,
    -- vehicles
    spawnvehicle = 2, deletevehicle = 1, repairvehicle = 1, cleanvehicle = 1, flipvehicle = 1, tunevehicle = 2,
    -- server
    announce = 2,
}

Config.BanIPs = false      -- also match IP addresses (can catch innocent people on shared connections)

-- Discord webhook for the audit log. Leave '' to log to the server console only.
Config.Webhook = ''
