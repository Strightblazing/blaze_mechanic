-- Blaze Mechanic: the main menu (Customize, Repair, Clean), mechanic spots and the /mechanic command.
Mechanic = {}

local RES = GetCurrentResourceName()
local working = false

local function money(n) return ('$%s'):format(tostring(math.floor(n)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')) end

local function servicePrice(ctx, kind) return Mods.serviceFee(ctx, kind) end

local function priceText(p) return p > 0 and money(p) or 'Free' end

--- The vehicle the player is driving, or nil
local function drivenVehicle()
    local v = cache.vehicle
    if v and GetPedInVehicleSeat(v, -1) == cache.ped then return v end
end

local function repair(v)
    SetVehicleFixed(v)
    SetVehicleDeformationFixed(v)
    SetVehicleEngineHealth(v, 1000.0)
    SetVehicleBodyHealth(v, 1000.0)
    SetVehiclePetrolTankHealth(v, 1000.0)
    SetVehicleUndriveable(v, false)
    for i = 0, 7 do SetVehicleTyreFixed(v, i) end
    if Config.UseVehicleDeformation and GetResourceState('VehicleDeformation') == 'started' then
        pcall(function() exports.VehicleDeformation:FixVehicleDeformation(v) end)
    end
end

local function clean(v)
    SetVehicleDirtLevel(v, 0.0)
    WashDecalsFromVehicle(v, 1.0)
end

local SERVICES = {
    repair = { label = 'Repairing vehicle...', done = 'Vehicle repaired', apply = repair, icon = 'screwdriver-wrench' },
    clean = { label = 'Washing vehicle...', done = 'Vehicle washed', apply = clean, icon = 'soap' },
}

--- Water spray on the car while it's washed. Returns a function that stops it.
local function spray(v)
    if Config.CarWashSpray == false then return function() end end
    local ok = pcall(lib.requestNamedPtfxAsset, 'core', 3000)
    if not ok then return function() end end
    local min, max = GetModelDimensions(GetEntityModel(v))
    local handles = {}
    for _, off in ipairs({ vec3(min.x - 0.3, 0.0, max.z), vec3(max.x + 0.3, 0.0, max.z), vec3(0.0, max.y + 0.3, max.z), vec3(0.0, min.y - 0.3, max.z) }) do
        UseParticleFxAssetNextCall('core')
        handles[#handles + 1] = StartParticleFxLoopedOnEntity('ent_amb_waterfall_splash_p', v, off.x, off.y, off.z, 0.0, 0.0, 0.0, 1.0, false, false, false)
    end
    return function() for _, h in ipairs(handles) do StopParticleFxLooped(h, false) end end
end

local EMERGENCY_CLASS = 18

--- Anyone besides you in the driver seat?
local function someoneElseDriving(v)
    local driver = GetPedInVehicleSeat(v, -1)
    return driver ~= 0 and driver ~= cache.ped
end

-- On foot (prop shops): what you do while you work on the car
local FOOT_ANIMS = {
    repair = { dict = 'mini@repair', clip = 'fixing_a_ped', flag = 1 },
    clean = { dict = 'timetable@floyd@clean_kitchen@base', clip = 'base', flag = 1 },
}

--- Repair or clean: the work first (can be cancelled, nothing is paid), then pay, then it's done.
--- onFoot: worked on from outside the car (prop shops), so you face it and play a work animation.
local function service(where, ctx, v, kind, onFoot)
    if working then return end
    local s = SERVICES[kind]
    working = true
    if Hud then Hud.set(false, 'work') end -- client/hud.lua missing (resource not refreshed): carry on without it
    if onFoot then TaskTurnPedToFaceEntity(cache.ped, v, 800) Wait(800) end
    FreezeEntityPosition(v, true)
    local stopSpray = kind == 'clean' and spray(v) or function() end
    local finished = UI.progress({
        duration = Config.Durations[kind] or 5000, label = s.label, icon = s.icon, canCancel = true,
        disable = { car = true, move = true, combat = true },
        anim = onFoot and FOOT_ANIMS[kind] or nil,
    })
    stopSpray()
    FreezeEntityPosition(v, false)
    if onFoot then ClearPedTasks(cache.ped) end
    working = false
    if Hud then Hud.set(true, 'work') end -- client/hud.lua missing (resource not refreshed): carry on without it
    if not finished then return UI.notify({ type = 'inform', title = 'Blaze Mechanic', description = 'Cancelled.' }) end
    if not DoesEntityExist(v) then return UI.notify({ type = 'error', title = 'Blaze Mechanic', description = 'The vehicle is gone.' }) end
    if onFoot then
        if #(GetEntityCoords(cache.ped) - GetEntityCoords(v)) > 10.0 then
            return UI.notify({ type = 'error', title = 'Blaze Mechanic', description = 'You walked away from the vehicle.' })
        end
    elseif drivenVehicle() ~= v then
        return UI.notify({ type = 'error', title = 'Blaze Mechanic', description = 'You left the vehicle.' })
    end

    local ok, paid = lib.callback.await(RES .. ':service', false, where, kind, onFoot and NetworkGetNetworkIdFromEntity(v) or nil)
    if not ok then return UI.notify({ type = 'error', title = 'Blaze Mechanic', description = paid or 'Couldn\'t do that.' }) end
    s.apply(v)
    UI.notify({ type = 'success', title = 'Blaze Mechanic',
        description = s.done .. ((paid and paid > 0) and (' for ' .. money(paid)) or '') .. '.' })
end

--- Customize from outside: get in the driver seat first (the mod menu works from the driver seat)
local function customizeFrom(where, ctx, v, onFoot)
    if onFoot then
        if someoneElseDriving(v) then
            return UI.notify({ type = 'error', title = 'Blaze Mechanic', description = 'Someone is in the driver seat.' })
        end
        TaskWarpPedIntoVehicle(cache.ped, v, -1)
        local untilT = GetGameTimer() + 2000
        while GetPedInVehicleSeat(v, -1) ~= cache.ped and GetGameTimer() < untilT do Wait(50) end
        if GetPedInVehicleSeat(v, -1) ~= cache.ped then return end
        Wait(250) -- let the cache catch up
    end
    Customize.start(where, ctx, v)
end

local function pct(x) return math.max(0, math.min(100, math.floor(x / 10 + 0.5))) end

---@param where string 'command', 'admin' or a shop key
---@param vehicle? number a vehicle to work on from outside (prop shops); nil = the one you're driving
function Mechanic.open(where, vehicle)
    if working or Customize.active() then return end
    local onFoot = vehicle ~= nil
    local v = vehicle or drivenVehicle()
    if not v or not DoesEntityExist(v) then
        return UI.notify({ type = 'error', title = 'Blaze Mechanic', description = 'You need to be driving a vehicle.' })
    end

    local ctx, reason = lib.callback.await(RES .. ':access', false, where)
    if not ctx then return UI.notify({ type = 'error', title = 'Blaze Mechanic', description = reason or 'You can\'t use this.' }) end
    if ctx.emergencyOnly and GetVehicleClass(v) ~= EMERGENCY_CLASS then
        return UI.notify({ type = 'error', title = 'Blaze Mechanic', description = ctx.label .. ' only works on emergency vehicles.' })
    end

    -- a car wash washes right away, no menu
    if ctx.mode == 'carwash' then return service(where, ctx, v, 'clean', onFoot) end

    local engine, body = GetVehicleEngineHealth(v), GetVehicleBodyHealth(v)
    local dirt = GetVehicleDirtLevel(v) -- 0 clean .. 15 filthy
    local options = {}
    if ctx.options.customize ~= false then
        options[#options + 1] = { title = 'Customize', description = 'Performance, paint, wheels, lights, liveries, extras'
            .. (onFoot and ' (gets you in the driver seat)' or ''),
            icon = 'wrench', iconColor = '#5AA9FF', arrow = true,
            onSelect = function() CreateThread(function() customizeFrom(where, ctx, v, onFoot) end) end }
    end
    if ctx.options.repair ~= false then
        options[#options + 1] = { title = 'Repair Vehicle',
            description = ('Engine %d%% · Body %d%% · %s'):format(pct(engine), pct(body), priceText(servicePrice(ctx, 'repair'))),
            icon = 'screwdriver-wrench', iconColor = '#F0A93B', progress = pct(math.min(engine, body)),
            onSelect = function() CreateThread(function() service(where, ctx, v, 'repair', onFoot) end) end }
    end
    if ctx.options.clean ~= false then
        options[#options + 1] = { title = 'Car Wash',
            description = ('%d%% clean · %s'):format(math.floor((1 - dirt / 15) * 100 + 0.5), priceText(servicePrice(ctx, 'clean'))),
            icon = 'soap', iconColor = '#2DD4BF', progress = math.floor((1 - dirt / 15) * 100 + 0.5),
            onSelect = function() CreateThread(function() service(where, ctx, v, 'clean', onFoot) end) end }
    end
    if #options == 0 then options[1] = { title = 'Nothing offered here', readOnly = true, icon = 'circle-info' } end
    UI.context({ id = 'bm:main', title = ctx.label, options = options })
end

--- Prop shops: the nearest vehicle parked in the shop's area (nobody else driving it), or nil
function Mechanic.vehicleAt(shop)
    local c = vec3(shop.coords.x, shop.coords.y, shop.coords.z)
    local best, bestDist
    for _, v in ipairs(GetGamePool('CVehicle')) do
        local d = #(GetEntityCoords(v) - c)
        if d <= (shop.radius or 6.0) + 2.0 and (not bestDist or d < bestDist) and not someoneElseDriving(v) then
            best, bestDist = v, d
        end
    end
    return best
end

function Mechanic.isEmergency(v) return v and GetVehicleClass(v) == EMERGENCY_CLASS end

exports('Open', Mechanic.open)

--- Straight into Customize for the vehicle you're driving (no main menu). where: 'fleet', 'command', 'admin' or a shop key.
--- Blaze Garages calls Customize('fleet') a moment after you take a fleet vehicle out of a job garage.
function Mechanic.customize(where)
    if working or Customize.active() then return false end
    local v = drivenVehicle()
    if not v or not DoesEntityExist(v) then return false end
    local ctx, reason = lib.callback.await(RES .. ':access', false, where or 'fleet')
    if not ctx then
        -- opened automatically for a fleet vehicle: say nothing (fleet customizing may just be turned off)
        if (where or 'fleet') ~= 'fleet' then UI.notify({ type = 'error', title = 'Blaze Mechanic', description = reason or 'You can\'t use this.' }) end
        return false
    end
    if ctx.options.customize == false then return false end
    CreateThread(function() customizeFrom(where or 'fleet', ctx, v, false) end)
    return true
end

exports('Customize', Mechanic.customize)

function Mechanic.busy() return working or Customize.active() end
function Mechanic.drivenVehicle() return drivenVehicle() end

---------------------------------------------------------------------------------------------------
-- Command
---------------------------------------------------------------------------------------------------
if Config.Command and Config.Command.enabled then
    RegisterCommand(Config.Command.name, function() Mechanic.open('command') end, false)
    TriggerEvent('chat:addSuggestion', '/' .. Config.Command.name, 'Open the mechanic menu (customize, repair, clean)')
end

if Config.AdminCommand and Config.AdminCommand.enabled then
    RegisterCommand(Config.AdminCommand.name, function() Mechanic.open('admin') end, false)
    TriggerEvent('chat:addSuggestion', '/' .. Config.AdminCommand.name, 'Admin: open the full mechanic menu anywhere, free')
end

