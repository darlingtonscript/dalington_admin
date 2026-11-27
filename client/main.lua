--[[
    Dalington Script
    Discord: https://discord.com/users/930243127812431873
    Please keep this credit in place.
]]

local RES = GetCurrentResourceName()

local S = { open = false, god = false, invis = false, nametags = false, coords = false, noclip = false, spectating = false, frozen = false }
local Noclip = { speed = (Config.Noclip and Config.Noclip.speed) or 1.0 }
local Spec = { thread = false }

local function nui(action, data) SendNUIMessage({ action = action, data = data or {} }) end
local function notify(msg, kind) Bridge.Notify(msg, kind) end

local function sendState()
    nui('state', { noclip = S.noclip, godmode = S.god, invisible = S.invis, nametags = S.nametags, coords = S.coords, spectating = S.spectating })
end

local function closeMenu()
    if not S.open then return end
    S.open = false
    SetNuiFocus(false, false)
    nui('close')
end

local function drawText2D(x, y, text, scale)
    SetTextFont(4)
    SetTextScale(0.0, scale or 0.36)
    SetTextColour(255, 255, 255, 235)
    SetTextOutline()
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(x, y)
end

local function drawText3D(x, y, z, text)
    SetDrawOrigin(x, y, z, 0)
    SetTextFont(4)
    SetTextScale(0.0, 0.32)
    SetTextColour(255, 255, 255, 235)
    SetTextOutline()
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(0.0, 0.0)
    ClearDrawOrigin()
end

-- the entity that should move when teleporting / flying: your vehicle if you drive one, else you
local function currentEntity()
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then
        local v = GetVehiclePedIsIn(ped, false)
        if GetPedInVehicleSeat(v, -1) == ped then return v end
    end
    return ped
end

local function waitCollision(ent, x, y, z)
    local t = GetGameTimer()
    while not HasCollisionLoadedAroundEntity(ent) and GetGameTimer() - t < 3000 do
        RequestCollisionAtCoord(x, y, z)
        Wait(0)
    end
end

-- ───────────────────────────── teleport ────────────────────────────────────
local function teleportTo(x, y, z)
    if not x or not y or not z then return end
    local ent = currentEntity()
    DoScreenFadeOut(250)
    while not IsScreenFadedOut() do Wait(0) end
    RequestCollisionAtCoord(x, y, z)
    SetEntityCoordsNoOffset(ent, x, y, z, false, false, false)
    waitCollision(ent, x, y, z)
    DoScreenFadeIn(250)
end

local function teleportToWaypoint()
    local blip = GetFirstBlipInfoId(8)
    if not DoesBlipExist(blip) then return notify('Place a waypoint on the map first.', 'error') end
    local c = GetBlipInfoIdCoord(blip)
    local ent = currentEntity()

    DoScreenFadeOut(250)
    while not IsScreenFadedOut() do Wait(0) end
    FreezeEntityPosition(ent, true)

    local z, found = 0.0, false
    for h = 1000.0, 0.0, -25.0 do
        SetEntityCoordsNoOffset(ent, c.x, c.y, h, false, false, false)
        RequestCollisionAtCoord(c.x, c.y, h)
        Wait(0)
        local ok, gz = GetGroundZFor_3dCoord(c.x, c.y, h, false)
        if ok then z, found = gz, true break end
    end

    SetEntityCoordsNoOffset(ent, c.x, c.y, (found and z or 60.0) + 1.0, false, false, false)
    waitCollision(ent, c.x, c.y, z)
    FreezeEntityPosition(ent, S.noclip or S.frozen)
    DoScreenFadeIn(250)
    if not found then notify('Could not find the ground there, placed you in the air.', 'inform') end
end

-- ───────────────────────────── noclip ──────────────────────────────────────
local function stopNoclip()
    if not S.noclip then return end
    S.noclip = false
    local ent = Noclip.ent
    local ped = PlayerPedId()
    if ent and DoesEntityExist(ent) then
        SetEntityCollision(ent, true, true)
        FreezeEntityPosition(ent, S.frozen)
        SetEntityInvincible(ent, S.god)
        SetEntityVelocity(ent, 0.0, 0.0, 0.0)
    end
    SetEntityVisible(ped, not S.invis, false)
    sendState()
end

local function startNoclip()
    local ent = currentEntity()
    local ped = PlayerPedId()
    Noclip.ent = ent
    S.noclip = true
    SetEntityCollision(ent, false, false)
    FreezeEntityPosition(ent, true)
    SetEntityInvincible(ent, true)
    if ent == ped and Config.Noclip.hidePlayer then SetEntityVisible(ped, false, false) end
    sendState()

    CreateThread(function()
        while S.noclip do
            Wait(0)
            if not DoesEntityExist(Noclip.ent) then break end

            DisableControlAction(0, 14, true); DisableControlAction(0, 15, true)
            DisableControlAction(0, 16, true); DisableControlAction(0, 17, true)
            DisableControlAction(0, 24, true); DisableControlAction(0, 25, true)
            DisableControlAction(0, 23, true); DisableControlAction(0, 75, true)
            DisableControlAction(0, 37, true)

            if IsDisabledControlJustPressed(0, 15) then Noclip.speed = math.min(Noclip.speed + 0.25, 12.0) end
            if IsDisabledControlJustPressed(0, 14) then Noclip.speed = math.max(Noclip.speed - 0.25, 0.1) end

            local rot = GetGameplayCamRot(2)
            local pitch, yaw = math.rad(rot.x), math.rad(rot.z)
            local cp = math.abs(math.cos(pitch))
            local fwd = vector3(-math.sin(yaw) * cp, math.cos(yaw) * cp, math.sin(pitch))
            local right = vector3(math.cos(yaw), math.sin(yaw), 0.0)
            local up = vector3(0.0, 0.0, 1.0)

            local mult = 1.0
            if IsControlPressed(0, 21) then mult = 4.0 end   -- shift
            if IsControlPressed(0, 19) then mult = 0.2 end   -- left alt

            local mv = vector3(0.0, 0.0, 0.0)
            if IsControlPressed(0, 32) then mv = mv + fwd end
            if IsControlPressed(0, 33) then mv = mv - fwd end
            if IsControlPressed(0, 35) then mv = mv + right end
            if IsControlPressed(0, 34) then mv = mv - right end
            if IsControlPressed(0, 38) then mv = mv + up end
            if IsControlPressed(0, 44) then mv = mv - up end

            local pos = GetEntityCoords(Noclip.ent) + mv * (Noclip.speed * mult * 14.0 * GetFrameTime())
            SetEntityCoordsNoOffset(Noclip.ent, pos.x, pos.y, pos.z, true, true, true)
            SetEntityHeading(Noclip.ent, rot.z)

            drawText2D(0.5, 0.925, ('NOCLIP   speed x%.2f   W A S D move   E / Q up and down   Shift fast   Alt slow   Scroll speed'):format(Noclip.speed), 0.33)
        end
        stopNoclip()
    end)
end

local function toggleNoclip()
    if S.noclip then stopNoclip() else
        if S.spectating then return notify('Stop spectating first.', 'error') end
        startNoclip()
    end
end

-- ───────────────────────────── spectate ────────────────────────────────────
local function stopSpectate()
    if not S.spectating then return end
    S.spectating = false
    local me = PlayerPedId()
    DoScreenFadeOut(200)
    while not IsScreenFadedOut() do Wait(0) end
    NetworkSetInSpectatorMode(false, me)
    if Spec.origin then SetEntityCoordsNoOffset(me, Spec.origin.x, Spec.origin.y, Spec.origin.z, false, false, false) end
    SetEntityVisible(me, not S.invis, false)
    SetEntityCollision(me, true, true)
    FreezeEntityPosition(me, S.frozen)
    SetEntityInvincible(me, S.god)
    if Spec.origin then waitCollision(me, Spec.origin.x, Spec.origin.y, Spec.origin.z) end
    DoScreenFadeIn(200)
    sendState()
end

local function startSpectate(d)
    if S.noclip then stopNoclip() end
    local me = PlayerPedId()

    if not S.spectating then
        Spec.origin = GetEntityCoords(me)
        S.spectating = true
        SetEntityVisible(me, false, false)
        SetEntityCollision(me, false, false)
        FreezeEntityPosition(me, true)
        SetEntityInvincible(me, true)
    else
        NetworkSetInSpectatorMode(false, me) -- switching target
    end

    Spec.target, Spec.name = d.target, d.name
    closeMenu()

    DoScreenFadeOut(250)
    while not IsScreenFadedOut() do Wait(0) end
    SetEntityCoordsNoOffset(me, d.x, d.y, d.z, false, false, false)
    RequestCollisionAtCoord(d.x, d.y, d.z)

    -- wait until the target player has streamed in on our client
    local tped = 0
    local t = GetGameTimer()
    while GetGameTimer() - t < 8000 do
        local tp = GetPlayerFromServerId(d.target)
        if tp ~= -1 then
            tped = GetPlayerPed(tp)
            if tped ~= 0 and DoesEntityExist(tped) then break end
        end
        Wait(100)
    end

    if tped == 0 or not DoesEntityExist(tped) then
        DoScreenFadeIn(250)
        notify('Could not load that player. They may have disconnected.', 'error')
        stopSpectate()
        return
    end

    NetworkSetInSpectatorMode(true, tped)
    DoScreenFadeIn(250)
    sendState()
    notify(('Spectating %s. Press BACKSPACE to stop.'):format(d.name or tostring(d.target)), 'inform')

    if Spec.thread then return end
    Spec.thread = true
    CreateThread(function()
        while S.spectating do
            Wait(0)
            drawText2D(0.5, 0.925, ('SPECTATING [%s] %s   -   BACKSPACE to stop'):format(tostring(Spec.target), Spec.name or ''), 0.36)
            if IsControlJustPressed(0, 177) then stopSpectate() break end

            local tp = GetPlayerFromServerId(Spec.target)
            local ped = tp ~= -1 and GetPlayerPed(tp) or 0
            if ped == 0 or not DoesEntityExist(ped) then
                notify('The player you were spectating is no longer available.', 'inform')
                stopSpectate()
                break
            end
            -- keep our invisible body near them so they stay streamed in
            local tc = GetEntityCoords(ped)
            local me2 = PlayerPedId()
            if #(GetEntityCoords(me2) - tc) > 60.0 then
                SetEntityCoordsNoOffset(me2, tc.x, tc.y, tc.z, false, false, false)
            end
        end
        Spec.thread = false
    end)
end

-- ───────────────────────────── vehicles ────────────────────────────────────
local function targetVehicle()
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then return GetVehiclePedIsIn(ped, false) end
    local c = GetEntityCoords(ped)
    local v = GetClosestVehicle(c.x, c.y, c.z, 6.0, 0, 70)
    if v ~= 0 and DoesEntityExist(v) then return v end
    return nil
end

local function takeControl(ent)
    local t = GetGameTimer()
    NetworkRequestControlOfEntity(ent)
    while not NetworkHasControlOfEntity(ent) and GetGameTimer() - t < 600 do
        NetworkRequestControlOfEntity(ent)
        Wait(0)
    end
end

local function removeVehicle(v)
    takeControl(v)
    SetEntityAsMissionEntity(v, true, true)
    DeleteVehicle(v)
end

local function loadVehModel(name)
    local hash = joaat(name)
    if not IsModelInCdimage(hash) or not IsModelAVehicle(hash) then return nil end
    RequestModel(hash)
    local t = GetGameTimer()
    while not HasModelLoaded(hash) do
        Wait(0)
        if GetGameTimer() - t > 8000 then return nil end
    end
    return hash
end

-- ───────────────────────────── action table ────────────────────────────────
local Do = {}

Do.noclip = function() closeMenu(); toggleNoclip() end

Do.godmode = function()
    S.god = not S.god
    SetPlayerInvincible(PlayerId(), S.god)
    SetEntityInvincible(PlayerPedId(), S.god or S.noclip or S.spectating)
    sendState()
    notify('God mode ' .. (S.god and 'on' or 'off'), 'inform')
end

Do.invisible = function()
    S.invis = not S.invis
    SetEntityVisible(PlayerPedId(), not S.invis, false)
    sendState()
    notify('Invisibility ' .. (S.invis and 'on' or 'off'), 'inform')
end

Do.heal = function()
    local ped = PlayerPedId()
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
    ClearPedBloodDamage(ped)
    notify('Healed.', 'success')
end

Do.armor = function()
    SetPedArmour(PlayerPedId(), 100)
    notify('Armor restored.', 'success')
end

Do.nametags = function() S.nametags = not S.nametags; sendState() end
Do.coords = function() S.coords = not S.coords; sendState() end

Do.tpwaypoint = function() closeMenu(); teleportToWaypoint() end
Do.tpcoords = function(d)
    local x, y, z = tonumber(d.x), tonumber(d.y), tonumber(d.z)
    if not x or not y or not z then return notify('Enter valid X, Y and Z numbers.', 'error') end
    closeMenu()
    teleportTo(x, y, z)
end
Do.teleport = function(d) teleportTo(d.x, d.y, d.z) end -- sent by the server for goto / bring

Do.spectate = function(d) startSpectate(d) end

Do.freeze = function(d)
    S.frozen = d.state and true or false
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, S.frozen)
    if IsPedInAnyVehicle(ped, false) then FreezeEntityPosition(GetVehiclePedIsIn(ped, false), S.frozen) end
    notify(S.frozen and 'You were frozen by staff.' or 'You were unfrozen.', 'inform')
end

Do.revive = function()
    local ped = PlayerPedId()
    local c = GetEntityCoords(ped)
    if IsEntityDead(ped) then
        NetworkResurrectLocalPlayer(c.x, c.y, c.z, GetEntityHeading(ped), true, false)
        ped = PlayerPedId()
    end
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
    ClearPedBloodDamage(ped)
    ClearPedTasksImmediately(ped)
    for _, ev in ipairs(Config.ReviveEvents or {}) do TriggerEvent(ev) end
    notify('You were revived by staff.', 'success')
end

Do.spawnvehicle = function(d)
    local name = tostring(d.model or ''):lower():gsub('%s+', '')
    if name == '' then return end
    local hash = loadVehModel(name)
    if not hash then return notify(('"%s" is not a valid vehicle model.'):format(name), 'error') end

    local ped = PlayerPedId()
    if Config.ReplaceCurrentVehicle and IsPedInAnyVehicle(ped, false) then
        local old = GetVehiclePedIsIn(ped, false)
        if GetPedInVehicleSeat(old, -1) == ped then removeVehicle(old) end
    end

    local pos = GetOffsetFromEntityInWorldCoords(ped, 0.0, 4.5, 0.5)
    local veh = CreateVehicle(hash, pos.x, pos.y, pos.z, GetEntityHeading(ped), true, false)
    SetEntityAsMissionEntity(veh, true, true)
    SetVehicleOnGroundProperly(veh)
    local plate = ('ADM%04d'):format(math.random(0, 9999))
    SetVehicleNumberPlateText(veh, plate)
    SetPedIntoVehicle(ped, veh, -1)
    SetVehicleEngineOn(veh, true, true, false)
    SetModelAsNoLongerNeeded(hash)
    Bridge.OnVehicleSpawned(veh, plate)
end

Do.deletevehicle = function(d)
    if d.mode == 'radius' then
        local radius = tonumber(d.radius) or 25.0
        local c = GetEntityCoords(PlayerPedId())
        local n = 0
        for _, veh in ipairs(GetGamePool('CVehicle')) do
            if #(GetEntityCoords(veh) - c) <= radius and IsVehicleSeatFree(veh, -1) and GetVehicleNumberOfPassengers(veh) == 0 then
                removeVehicle(veh)
                n = n + 1
            end
        end
        return notify(('Deleted %d empty vehicle(s) within %dm.'):format(n, radius), 'success')
    end
    local v = targetVehicle()
    if not v then return notify('No vehicle nearby.', 'error') end
    removeVehicle(v)
    notify('Vehicle deleted.', 'success')
end

Do.repairvehicle = function()
    local v = targetVehicle()
    if not v then return notify('No vehicle nearby.', 'error') end
    SetVehicleFixed(v)
    SetVehicleDeformationFixed(v)
    SetVehicleEngineHealth(v, 1000.0)
    SetVehicleBodyHealth(v, 1000.0)
    SetVehicleDirtLevel(v, 0.0)
    SetVehicleFuelLevel(v, 100.0)
    notify('Vehicle repaired.', 'success')
end

Do.cleanvehicle = function()
    local v = targetVehicle()
    if not v then return notify('No vehicle nearby.', 'error') end
    SetVehicleDirtLevel(v, 0.0)
    WashDecalsFromVehicle(v, 1.0)
    notify('Vehicle cleaned.', 'success')
end

Do.flipvehicle = function()
    local v = targetVehicle()
    if not v then return notify('No vehicle nearby.', 'error') end
    takeControl(v)
    SetVehicleOnGroundProperly(v)
    notify('Vehicle flipped upright.', 'success')
end

Do.tunevehicle = function()
    local v = targetVehicle()
    if not v then return notify('No vehicle nearby.', 'error') end
    takeControl(v)
    SetVehicleModKit(v, 0)
    for _, modType in ipairs({ 11, 12, 13, 15, 16 }) do -- engine, brakes, transmission, suspension, armor
        local n = GetNumVehicleMods(v, modType)
        if n > 0 then SetVehicleMod(v, modType, n - 1, false) end
    end
    ToggleVehicleMod(v, 18, true) -- turbo
    notify('Performance upgrades applied.', 'success')
end

RegisterNetEvent(RES .. ':client:do', function(action, data)
    local f = Do[action]
    if f then f(type(data) == 'table' and data or {}) end
end)

-- ───────────────────────────── menu ────────────────────────────────────────
local function presetsForUi()
    local out = {}
    for _, p in ipairs(Config.TeleportPresets or {}) do
        out[#out + 1] = { label = p.label, x = p.coords.x, y = p.coords.y, z = p.coords.z }
    end
    return out
end

RegisterNetEvent(RES .. ':client:open', function(level, allowed)
    S.open = true
    SetNuiFocus(true, true)
    nui('open', {
        level = level, allowed = allowed, reasons = Config.Reasons, durations = Config.BanDurations,
        vehicles = Config.FavoriteVehicles, presets = presetsForUi(),
        state = { noclip = S.noclip, godmode = S.god, invisible = S.invis, nametags = S.nametags, coords = S.coords, spectating = S.spectating },
    })
end)

RegisterNetEvent(RES .. ':client:players', function(list) nui('players', list) end)
RegisterNetEvent(RES .. ':client:playerInfo', function(info) nui('playerInfo', info) end)
RegisterNetEvent(RES .. ':client:bans', function(list) nui('bans', list) end)
RegisterNetEvent(RES .. ':client:announce', function(text, by) nui('announce', { text = text, by = by }) end)

RegisterNUICallback('close', function(_, cb) closeMenu(); cb({}) end)

RegisterNUICallback('action', function(d, cb)
    if d.action == 'stopspectate' then
        CreateThread(stopSpectate)
    elseif type(d.action) == 'string' then
        TriggerServerEvent(RES .. ':server:action', d.action, d.data or {})
    end
    cb({})
end)

RegisterNUICallback('getPlayers', function(_, cb) TriggerServerEvent(RES .. ':server:getPlayers'); cb({}) end)
RegisterNUICallback('getPlayerInfo', function(d, cb) TriggerServerEvent(RES .. ':server:getPlayerInfo', d.target); cb({}) end)
RegisterNUICallback('getBans', function(_, cb) TriggerServerEvent(RES .. ':server:getBans'); cb({}) end)
RegisterNUICallback('getCoords', function(_, cb)
    local ped = PlayerPedId()
    local c = GetEntityCoords(ped)
    cb({ x = c.x, y = c.y, z = c.z, h = GetEntityHeading(ped) })
end)

RegisterCommand(Config.Command, function() TriggerServerEvent(RES .. ':server:open') end, false)
if Config.OpenKey and Config.OpenKey ~= '' then
    RegisterKeyMapping(Config.Command, 'Open the admin menu', 'keyboard', Config.OpenKey)
end

-- ───────────────────────────── background loops ────────────────────────────
CreateThread(function() -- god mode survives respawns
    while true do
        Wait(1000)
        if S.god then SetPlayerInvincible(PlayerId(), true) end
    end
end)

CreateThread(function() -- overhead names + coordinates overlay
    while true do
        if S.nametags or S.coords then
            Wait(0)
            local me = PlayerPedId()
            local mc = GetEntityCoords(me)
            if S.nametags then
                for _, pl in ipairs(GetActivePlayers()) do
                    local ped = GetPlayerPed(pl)
                    local c = GetEntityCoords(ped)
                    if #(mc - c) < 120.0 then
                        drawText3D(c.x, c.y, c.z + 1.05, ('[%d] %s'):format(GetPlayerServerId(pl), GetPlayerName(pl)))
                    end
                end
            end
            if S.coords then
                drawText2D(0.5, 0.02, ('X %.2f   Y %.2f   Z %.2f   H %.1f'):format(mc.x, mc.y, mc.z, GetEntityHeading(me)), 0.4)
            end
        else
            Wait(500)
        end
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= RES then return end
    SetNuiFocus(false, false)
    local ped = PlayerPedId()
    NetworkSetInSpectatorMode(false, ped)
    SetEntityCollision(ped, true, true)
    SetEntityVisible(ped, true, false)
    FreezeEntityPosition(ped, false)
    SetPlayerInvincible(PlayerId(), false)
    if Noclip.ent and DoesEntityExist(Noclip.ent) then
        SetEntityCollision(Noclip.ent, true, true)
        FreezeEntityPosition(Noclip.ent, false)
    end
end)
