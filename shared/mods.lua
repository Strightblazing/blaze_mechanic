-- Shared lists: which price category each vehicle property belongs to (server prices, client shows the total)
Mods = {}

local PERFORMANCE = { modEngine = true, modBrakes = true, modTransmission = true, modSuspension = true, modArmor = true,
    modTurbo = true }
local PAINT = { color1 = true, color2 = true, pearlescentColor = true, paintType1 = true, paintType2 = true,
    interiorColor = true, dashboardColor = true }
local WHEELS = { wheels = true, modFrontWheels = true, modBackWheels = true, modCustomTiresF = true,
    modCustomTiresR = true, wheelColor = true, modSmokeEnabled = true, tyreSmokeColor = true, wheelWidth = true,
    wheelSize = true, bulletProofTyres = true, driftTyres = true }
local LIGHTS = { modXenon = true, xenonColor = true, neonEnabled = true, neonColor = true }
-- not something you buy: changes with driving, damage or the plate itself
local IGNORE = { plate = true, fuelLevel = true, oilLevel = true, dirtLevel = true, bodyHealth = true, engineHealth = true,
    tankHealth = true, windows = true, doors = true, tyres = true, model = true }

---@param key string vehicle property name (lib.getVehicleProperties)
---@return string|nil category 'performance' | 'paint' | 'wheels' | 'lights' | 'cosmetic', nil when it isn't priced
function Mods.category(key)
    if IGNORE[key] then return nil end
    if PERFORMANCE[key] then return 'performance' end
    if PAINT[key] then return 'paint' end
    if WHEELS[key] then return 'wheels' end
    if LIGHTS[key] then return 'lights' end
    return 'cosmetic'
end

local function equal(a, b)
    if type(a) ~= type(b) then
        -- false and nil both mean "off"
        return (a == nil or a == false) and (b == nil or b == false)
    end
    if type(a) ~= 'table' then
        if type(a) == 'number' then return math.abs(a - b) < 0.001 end
        return a == b
    end
    for k, v in pairs(a) do if not equal(v, b[k]) then return false end end
    for k, v in pairs(b) do if a[k] == nil and not equal(v, nil) then return false end end
    return true
end

--- The properties that differ between two lib.getVehicleProperties snapshots
---@return string[] keys
function Mods.changed(before, after)
    local keys, seen = {}, {}
    for k, v in pairs(after or {}) do
        seen[k] = true
        if Mods.category(k) and not equal(before and before[k], v) then keys[#keys + 1] = k end
    end
    for k, v in pairs(before or {}) do
        if not seen[k] and Mods.category(k) and not equal(v, nil) then keys[#keys + 1] = k end
    end
    table.sort(keys)
    return keys
end

--- Price of a list of changed keys
---@param keys string[]
---@param multiplier? number
function Mods.price(keys, multiplier)
    local total = 0
    local prices = (Config.Prices or {}).mods or {}
    for _, k in ipairs(keys) do
        local cat = Mods.category(k)
        if cat then total += prices[cat] or 0 end
    end
    return math.floor(total * (multiplier or 1) + 0.5)
end
