--[[
    Dalington Script
    Discord: https://discord.com/users/930243127812431873
    Please keep this credit in place.
]]

local RES = GetCurrentResourceName()

print(('^5[%s]^7 by Dalington Script | Discord: https://discord.com/users/930243127812431873'):format(RES))

local Bans, Frozen = {}, {}
local seq = tonumber(GetResourceKvpString(RES .. ':seq')) or 0

local function notify(src, msg, kind) Bridge.Notify(src, msg, kind) end

-- ───────────────────────────── permissions ─────────────────────────────────
local function getLevel(src)
    if src == 0 then return 99 end -- server console
    local level = 0

    for _, id in ipairs(GetPlayerIdentifiers(src)) do
        local g = Config.Admins[id]
        if g then level = math.max(level, Config.Levels[g] or 0) end
    end

    if Config.UseAce then
        if IsPlayerAceAllowed(src, 'dalington_admin.superadmin') then level = math.max(level, 3)
        elseif IsPlayerAceAllowed(src, 'dalington_admin.admin') then level = math.max(level, 2)
        elseif IsPlayerAceAllowed(src, 'dalington_admin.mod') then level = math.max(level, 1) end
    end

    local g = Bridge.GetGroup(src)
    if g and Config.FrameworkGroups[g] then level = math.max(level, Config.FrameworkGroups[g]) end
    return level
end

-- ───────────────────────────── logging ─────────────────────────────────────
local function log(src, action, details)
    local who = src == 0 and 'Console' or ('%s [%d]'):format(GetPlayerName(src) or '?', src)
    local line = ('%s used "%s"%s'):format(who, action, details and (' - ' .. details) or '')
    print(('[%s] %s'):format(RES, line))
    if Config.Webhook and Config.Webhook ~= '' then
        PerformHttpRequest(Config.Webhook, function() end, 'POST', json.encode({
            username = 'Dalington Admin',
            embeds = {{ title = 'Admin action', description = line, color = 5793266, timestamp = os.date('!%Y-%m-%dT%H:%M:%SZ') }},
        }), { ['Content-Type'] = 'application/json' })
    end
end

local function ClientDo(target, action, data)
    TriggerClientEvent(RES .. ':client:do', target, action, data or {})
end

-- ───────────────────────────── bans ────────────────────────────────────────
local ID_TYPES = { license = true, license2 = true, steam = true, discord = true, fivem = true, xbl = true, live = true }

local function collectIds(src)
    local out = {}
    for _, v in ipairs(GetPlayerIdentifiers(src)) do
        local kind = v:match('^(%w+):')
        if kind and (ID_TYPES[kind] or (Config.BanIPs and kind == 'ip')) then out[#out + 1] = v end
    end
    return out
end

local function collectTokens(src)
    local t = {}
    for i = 0, (GetNumPlayerTokens(src) or 0) - 1 do t[#t + 1] = GetPlayerToken(src, i) end
    return t
end

local function saveBans() SetResourceKvp(RES .. ':bans', json.encode(Bans)) end

do
    local raw = GetResourceKvpString(RES .. ':bans')
    local list = raw and json.decode(raw) or nil
    if type(list) == 'table' then Bans = list end
end

local function toSet(list)
    local s = {}
    for _, v in ipairs(list or {}) do s[v] = true end
    return s
end

local function findBan(ids, tokens)
    local idSet, tkSet = toSet(ids), toSet(tokens)
    local now, expired, hit = os.time(), false, nil
    for i = #Bans, 1, -1 do
        local b = Bans[i]
        if b.expires and b.expires ~= 0 and b.expires <= now then
            table.remove(Bans, i)
            expired = true
        elseif not hit then
            for _, v in ipairs(b.ids or {}) do if idSet[v] then hit = b break end end
            if not hit then
                for _, v in ipairs(b.tokens or {}) do if tkSet[v] then hit = b break end end
            end
        end
    end
    if expired then saveBans() end
    return hit
end

local function banMessage(b)
    local exp = (b.expires and b.expires ~= 0) and os.date('%Y-%m-%d %H:%M', b.expires) or 'never (permanent)'
    return ('You are banned from this server.\nReason: %s\nBan ID: %s\nExpires: %s'):format(b.reason, tostring(b.id), exp)
end

AddEventHandler('playerConnecting', function(_, _, deferrals)
    local src = source
    deferrals.defer()
    Wait(0)
    deferrals.update('Checking ban list…')
    local ban = findBan(collectIds(src), collectTokens(src))
    if ban then deferrals.done(banMessage(ban)) else deferrals.done() end
end)

local function addBan(target, adminName, hours, reason)
    seq = seq + 1
    SetResourceKvp(RES .. ':seq', tostring(seq))
    local now = os.time()
    local b = {
        id = seq, name = GetPlayerName(target) or 'unknown', ids = collectIds(target), tokens = collectTokens(target),
        reason = reason, by = adminName, at = now, expires = hours > 0 and (now + hours * 3600) or 0,
    }
    Bans[#Bans + 1] = b
    saveBans()
    return b
end

-- ───────────────────────────── action handlers ─────────────────────────────
local H = {}

local function targetOf(src, d)
    local t = tonumber(d.target)
    if not t or not GetPlayerName(t) then notify(src, 'Player not found.', 'error') return nil end
    return t
end

-- admins cannot punish someone of equal or higher rank
local function canPunish(src, t)
    if t == src then return false end
    return getLevel(src) > getLevel(t)
end

local function reasonOf(d)
    local r = tostring(d.reason or ''):gsub('^%s+', ''):gsub('%s+$', '')
    if r == '' then r = 'No reason given' end
    return r:sub(1, 200)
end

H.kick = function(src, d)
    local t = targetOf(src, d); if not t then return end
    if not canPunish(src, t) then return notify(src, 'You cannot kick that player.', 'error') end
    local reason = reasonOf(d)
    local name = GetPlayerName(t)
    log(src, 'kick', ('%s [%d] - %s'):format(name, t, reason))
    DropPlayer(t, ('You were kicked by %s.\nReason: %s'):format(GetPlayerName(src), reason))
    notify(src, ('Kicked %s.'):format(name), 'success')
end

H.ban = function(src, d)
    local t = targetOf(src, d); if not t then return end
    if not canPunish(src, t) then return notify(src, 'You cannot ban that player.', 'error') end
    local hours = math.max(0, math.floor(tonumber(d.hours) or 0))
    local reason = reasonOf(d)
    local name = GetPlayerName(t)
    local b = addBan(t, GetPlayerName(src), hours, reason)
    log(src, 'ban', ('%s [%d] - %s - %s (ban #%d)'):format(name, t, reason, hours == 0 and 'permanent' or (hours .. 'h'), b.id))
    DropPlayer(t, banMessage(b))
    notify(src, ('Banned %s (ban #%d).'):format(name, b.id), 'success')
end

H.unban = function(src, d)
    local id = tonumber(d.banId)
    for i, b in ipairs(Bans) do
        if b.id == id then
            table.remove(Bans, i)
            saveBans()
            log(src, 'unban', ('#%d %s'):format(id, b.name))
            return notify(src, ('Unbanned %s.'):format(b.name), 'success')
        end
    end
    notify(src, 'Ban not found.', 'error')
end

H.freeze = function(src, d)
    local t = targetOf(src, d); if not t then return end
    if t ~= src and not canPunish(src, t) then return notify(src, 'You cannot freeze that player.', 'error') end
    Frozen[t] = not Frozen[t]
    ClientDo(t, 'freeze', { state = Frozen[t] })
    log(src, 'freeze', ('%s [%d] %s'):format(GetPlayerName(t), t, Frozen[t] and 'frozen' or 'unfrozen'))
    notify(src, ('%s %s.'):format(GetPlayerName(t), Frozen[t] and 'frozen' or 'unfrozen'), 'success')
end

H.revive = function(src, d)
    local t = src
    if d.target then
        t = targetOf(src, d)
        if not t then return end
    end
    ClientDo(t, 'revive')
    log(src, 'revive', ('%s [%d]'):format(GetPlayerName(t), t))
end

H.message = function(src, d)
    local t = targetOf(src, d); if not t then return end
    local text = tostring(d.text or ''):sub(1, 250)
    if text == '' then return end
    notify(t, ('Message from staff: %s'):format(text), 'inform')
    log(src, 'message', ('%s [%d]: %s'):format(GetPlayerName(t), t, text))
end

H.spectate = function(src, d)
    local t = targetOf(src, d); if not t then return end
    if t == src then return notify(src, 'You cannot spectate yourself.', 'error') end
    local c = GetEntityCoords(GetPlayerPed(t))
    ClientDo(src, 'spectate', { target = t, x = c.x, y = c.y, z = c.z, name = GetPlayerName(t) })
    log(src, 'spectate', ('%s [%d]'):format(GetPlayerName(t), t))
end

H.gotoplayer = function(src, d)
    local t = targetOf(src, d); if not t then return end
    local c = GetEntityCoords(GetPlayerPed(t))
    ClientDo(src, 'teleport', { x = c.x, y = c.y, z = c.z })
    log(src, 'goto', ('%s [%d]'):format(GetPlayerName(t), t))
end

H.bring = function(src, d)
    local t = targetOf(src, d); if not t then return end
    if t == src then return end
    local c = GetEntityCoords(GetPlayerPed(src))
    ClientDo(t, 'teleport', { x = c.x, y = c.y, z = c.z })
    log(src, 'bring', ('%s [%d]'):format(GetPlayerName(t), t))
end

H.announce = function(src, d)
    local text = tostring(d.text or ''):sub(1, 300)
    if text == '' then return end
    TriggerClientEvent(RES .. ':client:announce', -1, text, GetPlayerName(src))
    log(src, 'announce', text)
end

-- actions that only run on the admin's own client (still authorised here first)
for _, a in ipairs({ 'noclip', 'godmode', 'invisible', 'heal', 'armor', 'nametags', 'coords', 'tpwaypoint', 'tpcoords',
                      'spawnvehicle', 'deletevehicle', 'repairvehicle', 'cleanvehicle', 'flipvehicle', 'tunevehicle' }) do
    H[a] = function(src, d)
        ClientDo(src, a, d)
        if a == 'spawnvehicle' or a == 'tpcoords' or a == 'deletevehicle' then
            log(src, a, a == 'spawnvehicle' and tostring(d.model) or nil)
        end
    end
end

RegisterNetEvent(RES .. ':server:action', function(action, data)
    local src = source
    if type(action) ~= 'string' then return end
    local need = Config.Actions[action]
    local handler = H[action]
    if not need or not handler then return end
    if getLevel(src) < need then
        return notify(src, 'You do not have permission to do that.', 'error')
    end
    local ok, err = pcall(handler, src, type(data) == 'table' and data or {})
    if not ok then print(('[%s] action "%s" failed: %s'):format(RES, action, tostring(err))) end
end)

-- ───────────────────────────── data for the UI ─────────────────────────────
RegisterNetEvent(RES .. ':server:open', function()
    local src = source
    local lvl = getLevel(src)
    if lvl < Config.OpenLevel then
        return notify(src, 'You do not have permission to use the admin menu.', 'error')
    end
    local allowed = {}
    for a, need in pairs(Config.Actions) do allowed[a] = lvl >= need end
    TriggerClientEvent(RES .. ':client:open', src, lvl, allowed)
end)

RegisterNetEvent(RES .. ':server:getPlayers', function()
    local src = source
    if getLevel(src) < Config.OpenLevel then return end
    local out = {}
    for _, id in ipairs(GetPlayers()) do
        local p = tonumber(id)
        out[#out + 1] = {
            id = p, name = GetPlayerName(p) or '?', char = Bridge.GetName(p), ping = GetPlayerPing(p),
            level = getLevel(p), frozen = Frozen[p] or false,
        }
    end
    table.sort(out, function(a, b) return a.id < b.id end)
    TriggerClientEvent(RES .. ':client:players', src, out)
end)

RegisterNetEvent(RES .. ':server:getPlayerInfo', function(target)
    local src = source
    if getLevel(src) < Config.OpenLevel then return end
    target = tonumber(target)
    if not target or not GetPlayerName(target) then return end
    local ped = GetPlayerPed(target)
    local c = GetEntityCoords(ped)
    local ids = {}
    for _, v in ipairs(GetPlayerIdentifiers(target)) do
        if not v:match('^ip:') then ids[#ids + 1] = v end -- never show IPs
    end
    TriggerClientEvent(RES .. ':client:playerInfo', src, {
        id = target, name = GetPlayerName(target), char = Bridge.GetName(target), ping = GetPlayerPing(target),
        health = ped ~= 0 and GetEntityHealth(ped) or nil, armor = ped ~= 0 and GetPedArmour(ped) or nil,
        x = c.x, y = c.y, z = c.z, ids = ids, level = getLevel(target),
    })
end)

RegisterNetEvent(RES .. ':server:getBans', function()
    local src = source
    if getLevel(src) < (Config.Actions.banlist or 2) then return end
    local out = {}
    for i = #Bans, 1, -1 do
        local b = Bans[i]
        out[#out + 1] = { id = b.id, name = b.name, reason = b.reason, by = b.by, at = b.at, expires = b.expires }
    end
    TriggerClientEvent(RES .. ':client:bans', src, out)
end)

AddEventHandler('playerDropped', function() Frozen[source] = nil end)

-- /dalban <id> <hours|0> <reason...>  from the server console (handy in an emergency)
RegisterCommand('dalban', function(src, args)
    if src ~= 0 then return end
    local t, hours = tonumber(args[1]), tonumber(args[2])
    if not t or not hours or not GetPlayerName(t) then print('usage: dalban <serverId> <hours, 0=permanent> <reason>') return end
    table.remove(args, 1); table.remove(args, 1)
    local reason = #args > 0 and table.concat(args, ' ') or 'No reason given'
    local b = addBan(t, 'Console', math.floor(hours), reason)
    DropPlayer(t, banMessage(b))
    print(('banned #%d'):format(b.id))
end, true)
