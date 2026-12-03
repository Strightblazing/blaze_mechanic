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

local function typeName(shop) return shop.mode == 'carwash' and 'Car wash' or 'Service bay' end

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

--- "Free" or "Wash $50 · Repair $250 · Customize $100/change"
local function feeText(shop)
    if shop.free then return 'Free' end
    local ctx = { prices = shop.prices, multiplier = shop.priceMultiplier }
    local custom = shop.prices and shop.prices.customize
    return ('Wash $%d · Repair $%d · Customize %s'):format(Mods.serviceFee(ctx, 'clean'), Mods.serviceFee(ctx, 'repair'),
        custom and ('$%d/change'):format(custom) or 'config prices')
end

local function refreshData()
    data = lib.callback.await(RES .. ':builder:data', false)
    return data
end

local openList, openShop -- menus (defined below)

-- Props you can pick for "target a prop" shops (or type any model name in the form)
local PROPS = {
    { value = 'prop_toolchest_05', label = 'Tool chest (large)' }, { value = 'prop_toolchest_01', label = 'Tool chest (small)' },
    { value = 'prop_tool_bench02', label = 'Workbench' }, { value = 'prop_compressor_03', label = 'Air compressor' },
    { value = 'prop_carjack', label = 'Car jack' }, { value = 'prop_cs_bucket_s', label = 'Bucket (car wash)' },
}

--- Where a prop goes when it's placed: a step in front of you, facing you
local function propSpot()
    local c = GetOffsetFromEntityInWorldCoords(cache.ped, 0.0, 1.2, -0.95)
    return { x = math.floor(c.x * 100 + 0.5) / 100, y = math.floor(c.y * 100 + 0.5) / 100, z = math.floor(c.z * 100 + 0.5) / 100 },
        (GetEntityHeading(cache.ped) + 180.0) % 360
end

local function round2(n) return math.floor(n * 100 + 0.5) / 100 end

--- 3D ghost placement: a see-through copy of the prop (or a ghost circle of the bay area) follows where you aim.
--- Scroll = rotate (Shift = faster) · Left click / Enter = place · Right click / Backspace = cancel.
---@param opts { model?: string, radius?: number, heading?: number, color?: integer[] }
---@return table|nil coords { x, y, z }, number heading  (nil when cancelled)
local function place(opts)
    local raycast = lib.raycast.fromCamera or lib.raycast.cam
    local heading = opts.heading or ((GetEntityHeading(cache.ped) + 180.0) % 360)
    local ghost
    if opts.model then
        local model = joaat(opts.model)
        if IsModelInCdimage(model) then
            lib.requestModel(model, 5000)
            local c = GetEntityCoords(cache.ped)
            ghost = CreateObject(model, c.x, c.y, c.z - 5.0, false, false, false)
            SetEntityAlpha(ghost, 160, false)
            SetEntityCollision(ghost, false, false)
            FreezeEntityPosition(ghost, true)
            SetEntityInvincible(ghost, true)
            SetModelAsNoLongerNeeded(model)
        end
    end
    local col = opts.color or { 90, 169, 255 }
    local r = (opts.radius or 0) * 2.0
    UI.textUI('[Scroll] Rotate · [Shift] Faster · [Left click / Enter] Place · [Right click / Backspace] Cancel', { icon = 'cube' })

    local pos, result
    local placing = true
    -- the raycast waits a frame inside, so it runs on its own thread; the loop below runs every frame
    CreateThread(function()
        while placing do
            local hit, _, coords = raycast(1 | 16, 4, 25.0) -- the ghost has no collision, so it's never hit
            if hit and coords then pos = coords end
        end
    end)
    while true do
        -- keep the mouse buttons and wheel for placing (no shooting, no weapon wheel)
        for _, ctrl in ipairs({ 14, 15, 16, 17, 24, 25, 37, 140, 141, 142, 257, 263 }) do DisableControlAction(0, ctrl, true) end

        if pos then
            if ghost then
                SetEntityCoords(ghost, pos.x, pos.y, pos.z, false, false, false, false)
                SetEntityHeading(ghost, heading)
                PlaceObjectOnGroundProperly(ghost) -- same as the real prop, so what you see is what you get
            else
                -- a ghost of the bay area, with an arrow for the facing
                DrawMarker(1, pos.x, pos.y, pos.z - 0.2, 0, 0, 0, 0, 0, 0, r, r, 1.0, col[1], col[2], col[3], 70, false, false, 2, false, nil, nil, false)
                DrawMarker(2, pos.x, pos.y, pos.z + 1.5, 0, 0, 0, 0, 180.0, 0, 0.6, 0.6, 0.6, col[1], col[2], col[3], 180, true, true, 2, false, nil, nil, false)
            end
        end

        local step = IsControlPressed(0, 21) and 15.0 or 5.0 -- Shift = faster
        if IsDisabledControlJustPressed(0, 14) then heading = (heading - step) % 360 end -- wheel down
        if IsDisabledControlJustPressed(0, 15) then heading = (heading + step) % 360 end -- wheel up

        if pos and (IsDisabledControlJustPressed(0, 24) or IsControlJustPressed(0, 191)) then
            local at = ghost and GetEntityCoords(ghost) or pos
            result = { x = round2(at.x), y = round2(at.y), z = round2(at.z) }
            break
        end
        if IsDisabledControlJustPressed(0, 25) or IsControlJustPressed(0, 177) then break end
        Wait(0)
    end

    placing = false
    UI.textUI(false)
    if ghost and DoesEntityExist(ghost) then DeleteEntity(ghost) end
    if not result then notify('Placement cancelled.') return nil end
    return result, round2(heading)
end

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
    local function fee(kind) return shop.prices and shop.prices[kind] or nil end
    local prop = shop.prop or {}
    local propModel = prop.model or (shop.mode == 'carwash' and 'prop_cs_bucket_s' or 'prop_toolchest_05')
    local isPreset = false
    for _, p in ipairs(PROPS) do if p.value == propModel then isPreset = true end end

    local values = UI.input(isNew and 'New ' .. typeName(shop):lower() or ('Edit ' .. shop.label), {
        { type = 'input', label = 'Name', default = shop.label, required = true, max = 60 },                       -- 1
        { type = 'select', label = 'Type', default = shop.mode or 'menu', required = true, options = {              -- 2
            { value = 'menu', label = 'Service bay (menu: car wash, customize, repair)' },
            { value = 'carwash', label = 'Car wash (washes right away)' },
        } },
        { type = 'select', label = 'How you use it', default = shop.interact or 'zone', required = true, options = { -- 3
            { value = 'zone', label = 'Drive in and press E' },
            { value = 'prop', label = 'Target a prop from inside the vehicle' },
            { value = 'area', label = 'Target the area, no prop (from inside the vehicle or on foot)' },
        } },
        { type = 'select', label = 'Prop (prop shops only)', default = isPreset and propModel or PROPS[1].value, options = PROPS },     -- 4
        { type = 'input', label = 'Or any prop model (leave empty to use the one above)',                          -- 5
            default = not isPreset and propModel or nil, placeholder = 'prop_toolchest_05' },
        { type = 'multi-select', label = 'What the menu offers (mechanic shop)', default = offers, options = {      -- 6
            { value = 'customize', label = 'Customize' }, { value = 'repair', label = 'Repair' }, { value = 'clean', label = 'Car Wash' },
        } },
        { type = 'number', label = 'Radius (metres)', default = shop.radius or 6.0, min = 2, max = 30, precision = 1 }, -- 7
        { type = 'multi-select', label = 'Jobs that can use it (empty = anyone)', default = jobsDefault,          -- 8
            options = data.jobs, searchable = true },
        { type = 'checkbox', label = 'Those jobs must be on duty', checked = shop.onDuty == true },                 -- 9
        { type = 'checkbox', label = 'Emergency vehicles only', checked = shop.emergencyOnly == true },             -- 10
        { type = 'checkbox', label = 'Free (they pay nothing here)', checked = shop.free == true },                 -- 11
        { type = 'number', label = 'Car wash fee ($)', default = fee('clean'), min = 0, max = 1000000,             -- 12
            placeholder = ('Empty = config ($%d)'):format((Config.Prices or {}).clean or 0) },
        { type = 'number', label = 'Repair fee ($)', default = fee('repair'), min = 0, max = 1000000,              -- 13
            placeholder = ('Empty = config ($%d)'):format((Config.Prices or {}).repair or 0) },
        { type = 'number', label = 'Customize fee per change ($)', default = fee('customize'), min = 0, max = 1000000, -- 14
            placeholder = 'Empty = config prices per category' },
        { type = 'checkbox', label = 'Show on the map', checked = shop.blip ~= nil and shop.blip ~= false },       -- 15
        { type = 'select', label = 'Map icon', default = blip.sprite or (shop.mode == 'carwash' and 100 or 72), options = BLIP_ICONS }, -- 16
        { type = 'select', label = 'Map colour', default = blip.color or (shop.mode == 'carwash' and 3 or 47), options = BLIP_COLORS }, -- 17
    }, { submitText = 'Save' })
    if not values then return nil end

    local options = { customize = false, repair = false, clean = false }
    for _, v in ipairs(values[6] or {}) do options[v] = true end
    local jobs
    if type(values[8]) == 'table' and #values[8] > 0 then
        jobs = {}
        for _, name in ipairs(values[8]) do jobs[name] = (shop.jobs and shop.jobs[name]) or 0 end
    end
    local custom = type(values[5]) == 'string' and values[5]:gsub('%s', '') or ''
    local newProp
    if values[3] == 'prop' then
        local model = custom ~= '' and custom or values[4]
        local spot, heading = prop.coords, prop.heading
        if not spot or model ~= prop.model then
            -- new prop (or a different one): place it with the 3D ghost preview
            notify('Aim where the prop goes and place it.')
            local at, h = place({ model = model, heading = heading })
            if at then spot, heading = at, h elseif not spot then spot, heading = propSpot() end
        end
        newProp = { model = model, coords = spot, heading = heading or 0.0 }
    end
    return {
        label = values[1], mode = values[2], interact = values[3], prop = newProp, options = options,
        radius = tonumber(values[7]) or 6.0, jobs = jobs, onDuty = values[9] == true, emergencyOnly = values[10] == true,
        free = values[11] == true, priceMultiplier = shop.priceMultiplier,
        prices = { clean = tonumber(values[12]), repair = tonumber(values[13]), customize = tonumber(values[14]) },
        blip = values[15] == true and { sprite = tonumber(values[16]) or 72, color = tonumber(values[17]) or 47, scale = blip.scale or 0.7 } or false,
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
        local start = Config.Builder.newShop or {}
        local jobs
        if type(start.jobs) == 'table' then
            jobs = {}
            for name, grade in pairs(start.jobs) do jobs[name] = grade end
        end
        local draft = {
            label = mode == 'carwash' and 'Car Wash' or 'Service Bay', mode = mode, coords = here(), radius = 6.0,
            options = { customize = mode ~= 'carwash', repair = mode ~= 'carwash', clean = true },
            blip = { sprite = mode == 'carwash' and 100 or 446, color = mode == 'carwash' and 3 or 3, scale = 0.7 },
            -- first responders by default (Config.Builder.newShop)
            jobs = jobs, onDuty = start.onDuty == true, emergencyOnly = start.emergencyOnly == true, free = start.free == true,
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
    local isProp = shop.interact == 'prop' and shop.prop

    --- Save a copy of this shop with one change
    local function saveWith(change)
        CreateThread(function()
            local raw = {}
            for k, v in pairs(shop) do raw[k] = v end
            raw.blip = shop.blip or false
            if change(raw) == false then return openShop(key) end -- cancelled
            save(key, raw)
            openShop(key)
        end)
    end

    local how = isProp and ('Target the %s'):format(shop.prop.model) or shop.interact == 'area' and 'Target the area' or 'Drive in + E'
    local options = {
        { title = 'Edit details',
            description = ('%s · %s · %s · %s · %s%s%s'):format(typeName(shop), how, offersText(shop), whoText(shop), feeText(shop),
                shop.emergencyOnly and ' · Emergency vehicles only' or '', shop.blip and '' or ' · Hidden from the map'),
            icon = 'pen-to-square', iconColor = '#5AA9FF', onSelect = function()
                CreateThread(function()
                    local raw = details(shop, false)
                    if raw then save(key, raw) end
                    openShop(key)
                end)
            end },
        { title = 'Move (3D preview)',
            description = isProp and 'Aim where the bay centre (map blip) goes; the prop stays put'
                or 'A ghost of the bay area follows where you aim. Scroll rotates, left click places',
            icon = 'location-crosshairs', iconColor = '#F0A93B',
            onSelect = function()
                saveWith(function(raw)
                    -- the circle shows how far the E prompt / area target reaches
                    local reach = isProp and 1.0 or math.max(shop.radius or 6.0, Config.VehicleRange or 15.0)
                    local at = place({ radius = reach, color = shop.mode == 'carwash' and { 45, 212, 191 } or { 240, 169, 59 } })
                    if not at then return false end
                    raw.coords = at
                end)
            end },
        { title = 'Move here', description = 'Put this shop exactly where you are standing',
            icon = 'street-view', iconColor = '#8F99A5',
            onSelect = function() saveWith(function(raw) raw.coords = here() end) end },
    }
    if isProp then
        options[#options + 1] = { title = 'Place prop (3D preview)',
            description = 'A ghost of the prop follows where you aim. Scroll rotates, left click places',
            icon = 'cube', iconColor = '#A78BFA', onSelect = function()
                saveWith(function(raw)
                    local at, heading = place({ model = shop.prop.model, heading = shop.prop.heading })
                    if not at then return false end
                    raw.prop = { model = shop.prop.model, coords = at, heading = heading }
                end)
            end }
    end
    options[#options + 1] = { title = 'Teleport there', description = ('%.1f, %.1f, %.1f'):format(c.x, c.y, c.z),
        icon = 'person-walking-arrow-right', iconColor = '#8F99A5', onSelect = function()
            local ent = cache.vehicle and GetPedInVehicleSeat(cache.vehicle, -1) == cache.ped and cache.vehicle or cache.ped
            SetEntityCoords(ent, c.x, c.y, c.z + 0.5, false, false, false, false)
            openShop(key)
        end }
    options[#options + 1] = { title = 'Delete', description = 'Remove this shop for everyone', icon = 'trash', iconColor = '#E5484D',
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
        end }

    UI.context({
        id = 'bm:builder:shop', title = shop.label, menu = 'bm:builder',
        onBack = function() refreshData() openList(true) end,
        options = options,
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
        { title = 'New service bay here', description = 'Car wash, customize, repair · first responders, emergency vehicles', icon = 'plus',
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
    if #(Config.Locations or {}) > 0 then -- only when config.lua has shops of its own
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
    end

    local menu = { id = 'bm:builder', title = 'Service Bay Creator', options = options }
    if registerOnly then return UI.registerMenu(menu) end
    UI.context(menu)
end

RegisterCommand(Config.Builder.command, function()
    if not refreshData() then return notify('Only admins can use the shop creator.', 'error') end
    openList()
end, false)
TriggerEvent('chat:addSuggestion', '/' .. Config.Builder.command, 'Admin: create and edit mechanic shops and car washes')
