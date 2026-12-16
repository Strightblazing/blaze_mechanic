-- Blaze Economy: when blaze_economy is running, the bay fees in Config.Prices come from it (GlobalState.blazeEconomy,
-- refreshed whenever the owner applies new prices). config.lua's Config.Prices stays as the fallback, so Blaze Mechanic
-- works the same when blaze_economy is stopped. A bay's own fees (set in /mechanicbuilder) and free bays still win.
-- Off: Config.Economy = false in config.lua.
-- Which economy price each fee takes (change the ids to use other economy prices):
local MAP = {
    repair = 'mech_basic_repair',
    clean = 'mech_wash',
    mods = {
        performance = 'mech_brakes_level',
        cosmetic = 'mech_cosmetic',
        paint = 'mech_respray',
        wheels = 'mech_wheels',
        lights = 'mech_lights',
    },
}

local function copy(t)
    if type(t) ~= 'table' then return t end
    local o = {}
    for k, v in pairs(t) do o[k] = copy(v) end
    return o
end
local base = copy(Config.Prices or {})

local function apply(e)
    local prices = Config.Economy ~= false and type(e) == 'table' and e.prices or nil
    Config.Prices = Config.Prices or {}
    Config.Prices.mods = Config.Prices.mods or {}
    for key, id in pairs(MAP) do
        if type(id) == 'string' then Config.Prices[key] = prices and tonumber(prices[id]) or base[key] end
    end
    for key, id in pairs(MAP.mods) do
        Config.Prices.mods[key] = prices and tonumber(prices[id]) or (base.mods or {})[key]
    end
end

apply(GlobalState.blazeEconomy)
AddStateBagChangeHandler('blazeEconomy', 'global', function(_, _, value) apply(value) end)

-- Tell Blaze Economy what Blaze Mechanic charges on its own, so its preview shows "now -> after apply" (server only)
local function report()
    if not IsDuplicityVersion() or GetResourceState('blaze_economy') ~= 'started' then return end
    local own = {}
    for key, id in pairs(MAP) do if type(id) == 'string' then own[id] = base[key] end end
    for key, id in pairs(MAP.mods) do own[id] = (base.mods or {})[key] end
    pcall(function() exports.blaze_economy:ReportPrices(own, 'Blaze Mechanic config') end)
end
if IsDuplicityVersion() then
    CreateThread(function() Wait(2000) report() end)
    AddEventHandler('onResourceStart', function(res) if res == 'blaze_economy' then SetTimeout(1500, report) end end)
end
