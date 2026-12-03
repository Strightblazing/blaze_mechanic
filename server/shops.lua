--[[
    blaze_mechanic · server/shops.lua
    Every shop and car wash. The ones in config.lua (Config.Locations) are the defaults, keys 'd1', 'd2' ...;
    the in-game creator (/mechanicbuilder) saves its changes and new shops in the blaze_mechanic_shops table
    (a default that was edited or deleted is stored under its own key). Clients get the list live.
]]
local RES = GetCurrentResourceName()

Shops = {}
local ready = false

function IsMechanicAdmin(src)
    return Config.AdminAce and IsPlayerAceAllowed(src, Config.AdminAce) or false
end

local clamp = lib.math.clamp

local function vec(c)
    if type(c) ~= 'table' and type(c) ~= 'vector3' and type(c) ~= 'vector4' then return nil end
    local x, y, z = tonumber(c.x), tonumber(c.y), tonumber(c.z)
    if not x or not y or not z then return nil end
    return vec3(x, y, z)
end

--- A complete, safe shop from config.lua, the database or the creator. nil when it has no place.
function NormalizeShop(raw)
    if type(raw) ~= 'table' then return nil end
    local coords = vec(raw.coords)
    if not coords then return nil end

    local jobs
    if type(raw.jobs) == 'table' then
        jobs = {}
        for k, v in pairs(raw.jobs) do
            if type(k) == 'number' and type(v) == 'string' then jobs[v] = 0       -- { 'mechanic', 'tow' }
            elseif type(k) == 'string' then jobs[k] = math.max(0, math.floor(tonumber(v) or 0)) end -- { mechanic = 0 }
        end
        if next(jobs) == nil then jobs = nil end
    end

    local mode = raw.mode == 'carwash' and 'carwash' or 'menu'
    local o = type(raw.options) == 'table' and raw.options or {}
    local blip
    if raw.blip ~= false then
        local b = type(raw.blip) == 'table' and raw.blip or {}
        blip = {
            sprite = math.floor(tonumber(b.sprite) or (mode == 'carwash' and 100 or 72)),
            color = math.floor(tonumber(b.color) or (mode == 'carwash' and 3 or 47)),
            scale = clamp(tonumber(b.scale) or 0.7, 0.3, 1.5),
        }
    end

    -- 'zone' = drive in and press E; 'prop' = target a prop on foot; 'area' = target the bay area itself (no prop,
    -- from inside the vehicle or on foot). prop and area work on the vehicle you drive or the nearest one parked there
    local interact = (raw.interact == 'prop' or raw.interact == 'area') and raw.interact or 'zone'
    local prop
    if interact == 'prop' then
        local p = type(raw.prop) == 'table' and raw.prop or {}
        local model = type(p.model) == 'string' and p.model:match('^[%w_]+$') and p.model:sub(1, 64)
            or (mode == 'carwash' and 'prop_cs_bucket_s' or 'prop_toolchest_05')
        prop = { model = model, coords = vec(p.coords) or coords, heading = (tonumber(p.heading) or 0.0) % 360 }
    end

    -- this bay's own fees (nil = Config.Prices x priceMultiplier); customize is per change
    local prices
    if type(raw.prices) == 'table' then
        prices = {}
        for _, k in ipairs({ 'clean', 'repair', 'customize' }) do
            local n = tonumber(raw.prices[k])
            if n then prices[k] = clamp(math.floor(n + 0.5), 0, 1000000) end
        end
        if next(prices) == nil then prices = nil end
    end

    return {
        label = tostring(raw.label or (mode == 'carwash' and 'Car Wash' or 'Mechanic')):sub(1, 60),
        interact = interact,
        prop = prop,
        emergencyOnly = raw.emergencyOnly == true or nil,
        coords = coords,
        radius = clamp(tonumber(raw.radius) or 6.0, 2.0, 30.0),
        mode = mode,
        jobs = jobs,
        onDuty = jobs and raw.onDuty == true or nil,
        free = raw.free == true,
        priceMultiplier = clamp(tonumber(raw.priceMultiplier) or 1.0, 0.0, 10.0),
        prices = prices,
        options = { customize = o.customize ~= false, repair = o.repair ~= false, clean = o.clean ~= false },
        blip = blip,
    }
end

--- Plain table for the database (vectors become { x, y, z })
local function encode(shop)
    local copy = {}
    for k, v in pairs(shop) do copy[k] = v end
    if shop.coords then copy.coords = { x = shop.coords.x, y = shop.coords.y, z = shop.coords.z } end
    if shop.prop then
        local c = shop.prop.coords
        copy.prop = { model = shop.prop.model, heading = shop.prop.heading, coords = c and { x = c.x, y = c.y, z = c.z } or nil }
    end
    if shop.blip == nil and not shop.deleted then copy.blip = false end
    return json.encode(copy)
end

local function broadcast() TriggerClientEvent(RES .. ':shops', -1, Shops) end

function LoadShops()
    local map = {}
    for i, loc in ipairs(Config.Locations or {}) do map['d' .. i] = NormalizeShop(loc) end
    for _, row in ipairs(MySQL.query.await('SELECT skey, data FROM blaze_mechanic_shops') or {}) do
        local ok, d = pcall(json.decode, row.data)
        if ok and type(d) == 'table' then
            if d.deleted then map[row.skey] = nil else map[row.skey] = NormalizeShop(d) end
        end
    end
    Shops = map
    ready = true
    broadcast()
end

--- Save one shop (nil key = a new one). Returns the key.
function SaveShop(key, shop)
    key = key or ('c%d%02d'):format(os.time(), math.random(0, 99))
    MySQL.query.await('INSERT INTO blaze_mechanic_shops (skey, data) VALUES (?, ?) ON DUPLICATE KEY UPDATE data = VALUES(data)',
        { key, encode(shop) })
    Shops[key] = shop
    broadcast()
    return key
end

function DeleteShop(key)
    if key:sub(1, 1) == 'd' then
        -- a default from config.lua: remember it's deleted, so it doesn't come back on restart
        MySQL.query.await('INSERT INTO blaze_mechanic_shops (skey, data) VALUES (?, ?) ON DUPLICATE KEY UPDATE data = VALUES(data)',
            { key, json.encode({ deleted = true }) })
    else
        MySQL.query.await('DELETE FROM blaze_mechanic_shops WHERE skey = ?', { key })
    end
    Shops[key] = nil
    broadcast()
end

--- Put every default shop from config.lua back the way the config has it
function RestoreDefaultShops()
    MySQL.query.await('DELETE FROM blaze_mechanic_shops WHERE skey LIKE "d%"')
    LoadShops()
end

function ShopCount()
    local n = 0
    for _ in pairs(Shops) do n += 1 end
    return n
end

lib.callback.register(RES .. ':shops', function()
    local untilT = GetGameTimer() + 10000
    while not ready and GetGameTimer() < untilT do Wait(100) end
    return Shops
end)

CreateThread(function()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS `blaze_mechanic_shops` (
        `skey` VARCHAR(16) NOT NULL PRIMARY KEY,
        `data` LONGTEXT NOT NULL,
        `updated` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
    )]])
    LoadShops()
end)
