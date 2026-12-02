--[[
    blaze_mechanic · client/builder.lua
    /mechanicbuilder: the in-game shop creator (admins, Config.AdminAce). Make mechanic shops and car washes
    where you stand, pick what each one offers and who can use it, move, rename or delete them.
    Everything is saved on the server (server/builder.lua) and shows up for everyone at once.
]]
if not (Config.Builder and Config.Builder.enabled) then return end

local RES = GetCurrentResourceName()
local data          -- { shops, jobs } from the server while the creator is open
local showZones = false

local BLIP_ICONS = {
    { value = 72, label = 'Mechanic (spray booth)' }, { value = 446, label = 'Wrench' },
    { value = 402, label = 'Car repair' }, { value = 100, label = 'Car wash' }, { value = 326, label = 'Car' },
}
local BLIP_COLORS = {
    { value = 47, label = 'Orange' }, { value = 5, label = 'Yellow' }, { value = 3, label = 'Blue' },
    { value = 2, label = 'Green' }, { value = 1, label = 'Red' }, { value = 27, label = 'Purple' }, { value = 0, label = 'White' },
}

local function notify(text, kind) UI.notify({ title = 'Shop Creator', description = text, type = kind or 'inform' }) end

local function here()
    local c = GetEntityCoords(cache.ped)
    return { x = math.floor(c.x * 100 + 0.5) / 100, y = math.floor(c.y * 100 + 0.5) / 100, z = math.floor((c.z - 0.9) * 100 + 0.5) / 100 }
end

local function typeName(shop) return shop.mode == 'carwash' and 'Car wash' or 'Mechanic shop' end

local function whoText(shop)
    if not shop.jobs then return 'Anyone' end
    local list = {}
    for name in pairs(shop.jobs) do list[#list + 1] = name end
    table.sort(list)
    return table.concat(list, ', ') .. (shop.onDuty and ' (on duty)' or '')
end

local function offersText(shop)
    if shop.mode == 'carwash' then return 'Wash only' end
    local o, list = shop.options or {}, {}
    if o.customize ~= false then list[#list + 1] = 'Customize' end
    if o.repair ~= false then list[#list + 1] = 'Repair' end
    if o.clean ~= false then list[#list + 1] = 'Car Wash' end
    return #list > 0 and table.concat(list, ', ') or 'Nothing'
end

local function refreshData()
    data = lib.callback.await(RES .. ':builder:data', false)
    return data
end

local openList, openShop -- menus (defined below)

--- The details form. Returns the edited raw shop, or nil when cancelled.
local function details(shop, isNew)
    local jobsDefault = {}
    for name in pairs(shop.jobs or {}) do jobsDefault[#jobsDefault + 1] = name end
    local o = shop.options or {}
    local offers = {}
    if o.customize ~= false then offers[#offers + 1] = 'customize' end
    if o.repair ~= false then offers[#offers + 1] = 'repair' end
    if o.clean ~= false then offers[#offers + 1] = 'clean' end
    local blip = shop.blip or {}

    local values = UI.input(isNew and 'New ' .. typeName(shop):lower() or ('Edit ' .. shop.label), {
        { type = 'input', label = 'Name', default = shop.label, required = true, max = 60 },
        { type = 'select', label = 'Type', default = shop.mode or 'menu', required = true, options = {
            { value = 'menu', label = 'Mechanic shop (opens the menu)' },
            { value = 'carwash', label = 'Car wash (press E, washes right away)' },
        } },
        { type = 'multi-select', label = 'What the menu offers (mechanic shop)', default = offers, options = {
            { value = 'customize', label = 'Customize' }, { value = 'repair', label = 'Repair' }, { value = 'clean', label = 'Car Wash' },
        } },
        { type = 'number', label = 'Radius (metres)', default = shop.radius or 6.0, min = 2, max = 30, precision = 1 },
        { type = 'multi-select', label = 'Jobs that can use it (empty = anyone)', default = jobsDefault, options = data.jobs, searchable = true },
        { type = 'checkbox', label = 'Those jobs must be on duty', checked = shop.onDuty == true },
        { type = 'checkbox', label = 'Free (no charge here)', checked = shop.free == true },
        { type = 'number', label = 'Price multiplier (1 = config prices)', default = shop.priceMultiplier or 1.0, min = 0, max = 10, precision = 2 },
        { type = 'checkbox', label = 'Show on the map', checked = shop.blip ~= nil and shop.blip ~= false },
        { type = 'select', label = 'Map icon', default = blip.sprite or (shop.mode == 'carwash' and 100 or 72), options = BLIP_ICONS },
        { type = 'select', label = 'Map colour', default = blip.color or (shop.mode == 'carwash' and 3 or 47), options = BLIP_COLORS },
    }, { submitText = 'Save' })
    if not values then return nil end

    local options = { customize = false, repair = false, clean = false }
    for _, v in ipairs(values[3] or {}) do options[v] = true end
    local jobs
    if type(values[5]) == 'table' and #values[5] > 0 then
        jobs = {}
        for _, name in ipairs(values[5]) do jobs[name] = (shop.jobs and shop.jobs[name]) or 0 end
    end
    return {
        label = values[1], mode = values[2], options = options, radius = tonumber(values[4]) or 6.0,
        jobs = jobs, onDuty = values[6] == true, free = values[7] == true, priceMultiplier = tonumber(values[8]) or 1.0,
        blip = values[9] == true and { sprite = tonumber(values[10]) or 72, color = tonumber(values[11]) or 47, scale = blip.scale or 0.7 } or false,
        coords = shop.coords,
    }
end

local function save(key, raw)
    local ok, result = lib.callback.await(RES .. ':builder:save', false, key, raw)
    if not ok then notify(result or 'Couldn\'t save.', 'error') return nil end
    notify(('Saved "%s".'):format(raw.label), 'success')
    refreshData()
    return result
end

local function create(mode)
    CreateThread(function()
        local draft = {
            label = mode == 'carwash' and 'Car Wash' or 'Mechanic', mode = mode, coords = here(), radius = 6.0,
            options = { customize = mode ~= 'carwash', repair = mode ~= 'carwash', clean = true },
            blip = { sprite = mode == 'carwash' and 100 or 72, color = mode == 'carwash' and 3 or 47, scale = 0.7 },
        }
        local raw = details(draft, true)
        if not raw then return openList() end
        local key = save(nil, raw)
        if key and data and data.shops[key] then return openShop(key) end
        openList()
    end)
end

-- Draw every shop's area while "Show areas" is on
local function zonesThread()
    CreateThread(function()
        while showZones do
            local me = GetEntityCoords(cache.ped)
            for _, shop in pairs(ShopList or {}) do
                local c = vec3(shop.coords.x, shop.coords.y, shop.coords.z)
                if #(me - c) < 80.0 then
                    local r = (shop.radius or 6.0) * 2.0
                    local col = shop.mode == 'carwash' and { 45, 212, 191 } or { 240, 169, 59 }
                    DrawMarker(1, c.x, c.y, c.z - 0.2, 0, 0, 0, 0, 0, 0, r, r, 1.0, col[1], col[2], col[3], 70, false, false, 2, false, nil, nil, false)
                    DrawMarker(2, c.x, c.y, c.z + 1.5, 0, 0, 0, 0, 180.0, 0, 0.6, 0.6, 0.6, col[1], col[2], col[3], 180, true, true, 2, false, nil, nil, false)
                end
            end
            Wait(0)
        end
    end)
end

function openShop(key)
    local shop = data and data.shops[key]
    if not shop then return openList() end
    local c = shop.coords
    UI.context({
        id = 'bm:builder:shop', title = shop.label, menu = 'bm:builder',
        onBack = function() refreshData() openList(true) end,
        options = {
            { title = 'Edit details', description = ('%s · %s · %s'):format(typeName(shop), offersText(shop), whoText(shop)),
                icon = 'pen-to-square', iconColor = '#5AA9FF', onSelect = function()
                    CreateThread(function()
                        local raw = details(shop, false)
                        if raw then save(key, raw) end
                        openShop(key)
                    end)
                end },
            { title = 'Move here', description = 'Put this shop where you are standing', icon = 'location-crosshairs',
                iconColor = '#F0A93B', onSelect = function()
                    CreateThread(function()
                        local raw = {}
                        for k, v in pairs(shop) do raw[k] = v end
                        raw.coords = here()
                        raw.blip = shop.blip or false
                        save(key, raw)
                        openShop(key)
                    end)
                end },
            { title = 'Teleport there', description = ('%.1f, %.1f, %.1f'):format(c.x, c.y, c.z), icon = 'person-walking-arrow-right',
                iconColor = '#8F99A5', onSelect = function()
                    local ent = cache.vehicle and GetPedInVehicleSeat(cache.vehicle, -1) == cache.ped and cache.vehicle or cache.ped
                    SetEntityCoords(ent, c.x, c.y, c.z + 0.5, false, false, false, false)
                    openShop(key)
                end },
            { title = 'Delete', description = 'Remove this shop for everyone', icon = 'trash', iconColor = '#E5484D',
                onSelect = function()
                    CreateThread(function()
                        if UI.confirm({ header = 'Delete ' .. shop.label .. '?', content = 'It disappears for everyone right away.',
                            icon = 'trash', confirm = 'Delete', cancel = 'Keep' }) then
                            if lib.callback.await(RES .. ':builder:delete', false, key) then
                                notify(('Deleted "%s".'):format(shop.label), 'success')
                                refreshData()
                                return openList()
                            end
                            notify('Couldn\'t delete it.', 'error')
                        end
                        openShop(key)
                    end)
                end },
        },
    })
end

function openList(registerOnly)
    if not data then return end
    local me = GetEntityCoords(cache.ped)
    local list = {}
    for key, shop in pairs(data.shops) do
        list[#list + 1] = { key = key, shop = shop, dist = #(me - vec3(shop.coords.x, shop.coords.y, shop.coords.z)) }
    end
    table.sort(list, function(a, b) return a.dist < b.dist end)

    local options = {
        { title = 'New mechanic shop here', description = 'Opens the menu: customize, repair, car wash', icon = 'plus',
            iconColor = '#3DDC84', onSelect = function() create('menu') end },
        { title = 'New car wash here', description = 'Press E and it washes right away', icon = 'soap',
            iconColor = '#2DD4BF', onSelect = function() create('carwash') end },
        { title = showZones and 'Hide areas' or 'Show areas', description = 'Draw each shop\'s area on the ground nearby',
            icon = showZones and 'eye-slash' or 'eye', iconColor = '#8F99A5', onSelect = function()
                showZones = not showZones
                if showZones then zonesThread() end
                openList()
            end },
    }
    for _, item in ipairs(list) do
        local s = item.shop
        options[#options + 1] = {
            title = s.label, icon = s.mode == 'carwash' and 'soap' or 'wrench',
            iconColor = s.mode == 'carwash' and '#2DD4BF' or '#F0A93B', arrow = true,
            description = ('%s · %s · %dm away'):format(typeName(s), whoText(s), math.floor(item.dist + 0.5)),
            onSelect = function() openShop(item.key) end,
        }
    end
    options[#options + 1] = { title = 'Restore default shops', description = 'Put back the shops from config.lua the way the config has them',
        icon = 'rotate-left', iconColor = '#8F99A5', onSelect = function()
            CreateThread(function()
                if UI.confirm({ header = 'Restore default shops?', icon = 'rotate-left', confirm = 'Restore', cancel = 'Cancel',
                    content = 'Every shop from config.lua comes back as the config has it. Edits to them are lost. Shops you made stay.' }) then
                    lib.callback.await(RES .. ':builder:restore', false)
                    refreshData()
                    notify('Default shops restored.', 'success')
                end
                openList()
            end)
        end }

    local menu = { id = 'bm:builder', title = 'Shop Creator', options = options }
    if registerOnly then return UI.registerMenu(menu) end
    UI.context(menu)
end

RegisterCommand(Config.Builder.command, function()
    if not refreshData() then return notify('Only admins can use the shop creator.', 'error') end
    openList()
end, false)
TriggerEvent('chat:addSuggestion', '/' .. Config.Builder.command, 'Admin: create and edit mechanic shops and car washes')
