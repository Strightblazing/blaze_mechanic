-- Blaze Mechanic: the main menu (Customize, Repair, Clean), mechanic spots and the /mechanic command.
Mechanic = {}

local RES = GetCurrentResourceName()
local working = false

local function money(n) return ('$%s'):format(tostring(math.floor(n)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')) end

local function servicePrice(ctx, kind)
    if ctx.free then return 0 end
    return math.floor((Config.Prices[kind] or 0) * (ctx.multiplier or 1) + 0.5)
end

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

--- Repair or clean: the work first (can be cancelled, nothing is paid), then pay, then it's done
local function service(where, ctx, v, kind)
    if working then return end
    local s = SERVICES[kind]
    working = true
    FreezeEntityPosition(v, true)
    local stopSpray = kind == 'clean' and spray(v) or function() end
    local finished = UI.progress({
        duration = Config.Durations[kind] or 5000, label = s.label, icon = s.icon, canCancel = true,
        disable = { car = true, move = true, combat = true },
    })
    stopSpray()
    FreezeEntityPosition(v, false)
    working = false
    if not finished then return UI.notify({ type = 'inform', title = 'Blaze Mechanic', description = 'Cancelled.' }) end
    if drivenVehicle() ~= v then return UI.notify({ type = 'error', title = 'Blaze Mechanic', description = 'You left the vehicle.' }) end

    local ok, paid = lib.callback.await(RES .. ':service', false, where, kind)
    if not ok then return UI.notify({ type = 'error', title = 'Blaze Mechanic', description = paid or 'Couldn\'t do that.' }) end
    s.apply(v)
    UI.notify({ type = 'success', title = 'Blaze Mechanic',
        description = s.done .. ((paid and paid > 0) and (' for ' .. money(paid)) or '') .. '.' })
end

local function pct(x) return math.max(0, math.min(100, math.floor(x / 10 + 0.5))) end

---@param where string 'command', 'admin' or a shop key
function Mechanic.open(where)
    if working or Customize.active() then return end
    local v = drivenVehicle()
    if not v then return UI.notify({ type = 'error', title = 'Blaze Mechanic', description = 'You need to be driving a vehicle.' }) end

    local ctx, reason = lib.callback.await(RES .. ':access', false, where)
    if not ctx then return UI.notify({ type = 'error', title = 'Blaze Mechanic', description = reason or 'You can\'t use this.' }) end

    -- a car wash washes right away, no menu
    if ctx.mode == 'carwash' then return service(where, ctx, v, 'clean') end

    local engine, body = GetVehicleEngineHealth(v), GetVehicleBodyHealth(v)
    local dirt = GetVehicleDirtLevel(v) -- 0 clean .. 15 filthy
    local options = {}
    if ctx.options.customize ~= false then
        options[#options + 1] = { title = 'Customize', description = 'Performance, paint, wheels, lights, liveries, extras',
            icon = 'wrench', iconColor = '#5AA9FF', arrow = true,
            onSelect = function() CreateThread(function() Customize.start(where, ctx, v) end) end }
    end
    if ctx.options.repair ~= false then
        options[#options + 1] = { title = 'Repair Vehicle',
            description = ('Engine %d%% · Body %d%% · %s'):format(pct(engine), pct(body), priceText(servicePrice(ctx, 'repair'))),
            icon = 'screwdriver-wrench', iconColor = '#F0A93B', progress = pct(math.min(engine, body)),
            onSelect = function() CreateThread(function() service(where, ctx, v, 'repair') end) end }
    end
    if ctx.options.clean ~= false then
        options[#options + 1] = { title = 'Car Wash',
            description = ('%d%% clean · %s'):format(math.floor((1 - dirt / 15) * 100 + 0.5), priceText(servicePrice(ctx, 'clean'))),
            icon = 'soap', iconColor = '#2DD4BF', progress = math.floor((1 - dirt / 15) * 100 + 0.5),
            onSelect = function() CreateThread(function() service(where, ctx, v, 'clean') end) end }
    end
    if #options == 0 then options[1] = { title = 'Nothing offered here', readOnly = true, icon = 'circle-info' } end
    UI.context({ id = 'bm:main', title = ctx.label, options = options })
end

exports('Open', Mechanic.open)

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

