-- The mod menu. Every change shows on the vehicle right away; when you finish you keep it (and pay) or it goes
-- back to how it was. Menus are ox_lib context menus, drawn by Lation UI when it's running (bridge/ui.lua).
Customize = {}

local RES = GetCurrentResourceName()
local S        -- the open session: { where, ctx, vehicle, before, lastShow, busy, finishing }
local B = {}   -- menu builders by id: B[id](registerOnly)

local function money(n) return ('$%s'):format(tostring(math.floor(n)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')) end

local function priceOf(cat)
    if not S or S.ctx.free then return 0 end
    return Mods.categoryFee(S.ctx, cat)
end

local function priceTag(cat)
    local p = priceOf(cat)
    return p > 0 and (money(p) .. ' per change') or 'Free'
end

-- 'check' on the part that's on now
local function mark(on) return on and 'circle-check' or 'circle' end
local function markColor(on) return on and '#3DDC84' or '#8F99A5' end

--- Register (and show) a menu. Closing it with ESC ends the session; the back arrow rebuilds the parent first.
local function open(id, title, parent, options, registerOnly)
    if not S then return end
    if Camera.active() then
        -- every customize menu starts with the camera: hide the menu and look around, then come back to it
        table.insert(options, 1, { title = 'Move camera', icon = 'video', iconColor = '#8F99A5',
            description = 'Drag to turn, scroll to zoom, Space for doors, V for inside view',
            onSelect = function()
                S.busy = true
                CreateThread(function()
                    Camera.free(function()
                        if not S then return end
                        S.busy = false
                        if B[id] then B[id](false) end
                    end)
                end)
            end })
    end
    local menu = {
        id = id, title = title, menu = parent, options = options,
        onExit = function()
            local t = GetGameTimer()
            SetTimeout(300, function()
                -- still closed (no other menu or dialog opened since)? then the player is done
                if S and not S.busy and not S.finishing and S.lastShow <= t then Customize.finish() end
            end)
        end,
        onBack = function()
            if not S then return end
            S.lastShow = GetGameTimer()
            if parent and B[parent] then B[parent](true) end
        end,
    }
    if registerOnly then return UI.registerMenu(menu) end
    S.lastShow = GetGameTimer()
    UI.context(menu)
end

local function refresh(id) CreateThread(function() if S and B[id] then B[id](false) end end) end

--- Run something that opens a dialog (it would otherwise look like the menu was closed)
local function dialog(fn)
    CreateThread(function()
        if not S then return end
        S.busy = true
        local ok, err = pcall(fn)
        if not ok then print(('^1[%s]^7 %s'):format(RES, err)) end
        if S then S.busy = false; S.lastShow = GetGameTimer() end
    end)
end

local function hexInput(title)
    local values = UI.input(title, { { type = 'input', label = 'Hex colour', placeholder = '#FF0000', required = true } })
    local hex = values and tostring(values[1] or ''):gsub('#', '')
    if not hex or not hex:match('^%x%x%x%x%x%x$') then
        if values then UI.notify({ type = 'error', description = 'Use a hex colour like #FF0000.' }) end
        return nil
    end
    return tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16)
end

local function modLabel(vehicle, modType, index, fallback)
    if index < 0 then return 'Stock' end
    local label = GetModTextLabel(vehicle, modType, index)
    local text = label and label ~= '' and GetLabelText(label)
    if not text or text == 'NULL' or text == '' then text = ('%s %d'):format(fallback, index + 1) end
    return text
end

--- A menu listing every option of one mod slot
local function modSlot(id, parent, modType, label, levelNames)
    B[id] = function(r)
        local v = S.vehicle
        local cur = GetVehicleMod(v, modType)
        local options = {}
        for i = -1, GetNumVehicleMods(v, modType) - 1 do
            local name = levelNames and (i < 0 and 'Stock' or levelNames(i)) or modLabel(v, modType, i, label)
            options[#options + 1] = {
                title = name, icon = mark(i == cur), iconColor = markColor(i == cur),
                description = i == cur and 'Installed' or nil,
                onSelect = function()
                    SetVehicleMod(v, modType, i, GetVehicleModVariation(v, modType))
                    refresh(id)
                end,
            }
        end
        open(id, label, parent, options, r)
    end
    return B[id]
end

---------------------------------------------------------------------------------------------------
-- Root
---------------------------------------------------------------------------------------------------
B['bm:root'] = function(r)
    local v = S.vehicle
    local changed = Mods.changed(S.before, lib.getVehicleProperties(v))
    local total = Mods.customizeFee(S.ctx, changed)
    local summary = #changed == 0 and 'No changes yet'
        or ('%d change%s · %s'):format(#changed, #changed == 1 and '' or 's', total > 0 and money(total) or 'free')
    open('bm:root', 'Customize · ' .. GetDisplayNameFromVehicleModel(GetEntityModel(v)), nil, {
        { title = 'Save & finish', description = summary, icon = 'floppy-disk', iconColor = '#3DDC84',
            disabled = #changed == 0, onSelect = function() dialog(function() Customize.finish(true) end) end },
        { title = 'Discard changes', description = 'Put the vehicle back the way it came in', icon = 'rotate-left',
            iconColor = '#E5484D', onSelect = function() dialog(function() Customize.finish(false) end) end },
        { title = 'Performance', description = priceTag('performance'), icon = 'gauge-high', iconColor = '#E5484D', arrow = true,
            onSelect = function() refresh('bm:performance') end },
        { title = 'Body Parts', description = priceTag('cosmetic'), icon = 'car-side', iconColor = '#5AA9FF', arrow = true,
            onSelect = function() refresh('bm:body') end },
        { title = 'Paint', description = priceTag('paint'), icon = 'spray-can', iconColor = '#F472B6', arrow = true,
            onSelect = function() refresh('bm:paint') end },
        { title = 'Wheels', description = priceTag('wheels'), icon = 'circle-dot', iconColor = '#F0A93B', arrow = true,
            onSelect = function() refresh('bm:wheels') end },
        { title = 'Lights', description = priceTag('lights'), icon = 'lightbulb', iconColor = '#F5C542', arrow = true,
            onSelect = function() refresh('bm:lights') end },
        { title = 'Liveries', description = priceTag('cosmetic'), icon = 'paintbrush', iconColor = '#A78BFA', arrow = true,
            onSelect = function() refresh('bm:liveries') end },
        { title = 'Extras', description = 'Toggle the vehicle\'s extras · ' .. priceTag('cosmetic'), icon = 'puzzle-piece',
            iconColor = '#2DD4BF', arrow = true, onSelect = function() refresh('bm:extras') end },
        { title = 'Windows & Plate', description = 'Window tint and plate style · ' .. priceTag('cosmetic'),
            icon = 'id-card', iconColor = '#5AA9FF', arrow = true, onSelect = function() refresh('bm:windows') end },
        { title = 'Doors', description = 'Open doors, hood and trunk to have a look (free)', icon = 'door-open',
            iconColor = '#8F99A5', arrow = true, onSelect = function() refresh('bm:doors') end },
    }, r)
end

---------------------------------------------------------------------------------------------------
-- Performance
---------------------------------------------------------------------------------------------------
B['bm:performance'] = function(r)
    local v = S.vehicle
    local options = {}
    for _, slot in ipairs(Data.performance) do
        local count = GetNumVehicleMods(v, slot.type)
        if count > 0 then
            local id = 'bm:perf:' .. slot.type
            local names = slot.type == 16 and function(i) return ('Armor %d%%'):format((i + 1) * 20) end
                or function(i) return ('Level %d'):format(i + 1) end
            modSlot(id, 'bm:performance', slot.type, slot.label, names)
            local cur = GetVehicleMod(v, slot.type)
            options[#options + 1] = { title = slot.label, icon = slot.icon, arrow = true,
                description = cur < 0 and 'Stock' or names(cur), progress = math.floor((cur + 1) / count * 100),
                onSelect = function() refresh(id) end }
        end
    end
    local turbo = IsToggleModOn(v, 18)
    options[#options + 1] = { title = 'Turbo', icon = mark(turbo), iconColor = markColor(turbo),
        description = turbo and 'Installed · select to remove' or 'Not installed · select to install',
        onSelect = function() ToggleVehicleMod(v, 18, not turbo); refresh('bm:performance') end }
    open('bm:performance', 'Performance', 'bm:root', options, r)
end

---------------------------------------------------------------------------------------------------
-- Body parts
---------------------------------------------------------------------------------------------------
B['bm:body'] = function(r)
    local v = S.vehicle
    local options = {}
    for _, slot in ipairs(Data.body) do
        if GetNumVehicleMods(v, slot.type) > 0 then
            local id = 'bm:body:' .. slot.type
            modSlot(id, 'bm:body', slot.type, slot.label)
            options[#options + 1] = { title = slot.label, arrow = true, icon = 'wrench',
                description = modLabel(v, slot.type, GetVehicleMod(v, slot.type), slot.label),
                onSelect = function() refresh(id) end }
        end
    end
    if #options == 0 then options[1] = { title = 'No body parts for this vehicle', readOnly = true, icon = 'circle-info' } end
    open('bm:body', 'Body Parts', 'bm:root', options, r)
end

---------------------------------------------------------------------------------------------------
-- Paint
---------------------------------------------------------------------------------------------------
local TARGETS = {
    { key = 'primary', label = 'Primary Colour',
        get = function(v) local p = GetVehicleColours(v) return p end,
        set = function(v, c) local _, s = GetVehicleColours(v); ClearVehicleCustomPrimaryColour(v); SetVehicleColours(v, c, s) end,
        custom = function(v, r, g, b) SetVehicleCustomPrimaryColour(v, r, g, b) end,
        isCustom = function(v) return GetIsVehiclePrimaryColourCustom(v) end },
    { key = 'secondary', label = 'Secondary Colour',
        get = function(v) local _, s = GetVehicleColours(v) return s end,
        set = function(v, c) local p = GetVehicleColours(v); ClearVehicleCustomSecondaryColour(v); SetVehicleColours(v, p, c) end,
        custom = function(v, r, g, b) SetVehicleCustomSecondaryColour(v, r, g, b) end,
        isCustom = function(v) return GetIsVehicleSecondaryColourCustom(v) end },
    { key = 'pearl', label = 'Pearlescent',
        get = function(v) local p = GetVehicleExtraColours(v) return p end,
        set = function(v, c) local _, w = GetVehicleExtraColours(v); SetVehicleExtraColours(v, c, w) end },
    { key = 'wheel', label = 'Wheel Colour',
        get = function(v) local _, w = GetVehicleExtraColours(v) return w end,
        set = function(v, c) local p = GetVehicleExtraColours(v); SetVehicleExtraColours(v, p, c) end },
    { key = 'interior', label = 'Interior Colour',
        get = function(v) return GetVehicleInteriorColor(v) end,
        set = function(v, c) SetVehicleInteriorColor(v, c) end },
    { key = 'dashboard', label = 'Dashboard Colour',
        get = function(v) return GetVehicleDashboardColour(v) end,
        set = function(v, c) SetVehicleDashboardColor(v, c) end },
}

local function colorName(index)
    for _, g in ipairs(Data.colors) do
        for _, c in ipairs(g.list) do if c[1] == index then return c[2] end end
    end
    return ('Colour %d'):format(index)
end

local function colorMenus(t, parent, prefix)
    local id = (prefix or 'bm:paint:') .. t.key
    for gi, group in ipairs(Data.colors) do
        local gid = id .. ':' .. gi
        B[gid] = function(r)
            local v = S.vehicle
            local cur = t.get(v)
            local custom = t.isCustom and t.isCustom(v)
            local options = {}
            for _, c in ipairs(group.list) do
                local on = not custom and c[1] == cur
                options[#options + 1] = { title = c[2], icon = mark(on), iconColor = markColor(on),
                    onSelect = function() t.set(v, c[1]); refresh(gid) end }
            end
            open(gid, t.label .. ' · ' .. group.group, id, options, r)
        end
    end
    B[id] = function(r)
        local v = S.vehicle
        local options = {}
        for gi, group in ipairs(Data.colors) do
            options[#options + 1] = { title = group.group, icon = 'palette', arrow = true,
                onSelect = function() refresh(id .. ':' .. gi) end }
        end
        if t.custom then
            options[#options + 1] = { title = 'Custom colour', description = 'Any colour by hex code (#FF0000)',
                icon = 'eye-dropper', onSelect = function()
                    dialog(function()
                        local cr, cg, cb = hexInput(t.label)
                        if cr then t.custom(v, cr, cg, cb) end
                        if S then B[id](false) end
                    end)
                end }
        end
        open(id, t.label, parent, options, r)
    end
    return id
end

B['bm:paint'] = function(r)
    local v = S.vehicle
    local options = {}
    for _, t in ipairs(TARGETS) do
        local id = colorMenus(t, 'bm:paint')
        local desc = (t.isCustom and t.isCustom(v)) and 'Custom colour' or colorName(t.get(v))
        options[#options + 1] = { title = t.label, description = desc, icon = 'fill-drip', arrow = true,
            onSelect = function() refresh(id) end }
    end
    open('bm:paint', 'Paint', 'bm:root', options, r)
end

---------------------------------------------------------------------------------------------------
-- Wheels
---------------------------------------------------------------------------------------------------
local function wheelTypeName(t)
    for _, w in ipairs(Data.wheelTypes) do if w[1] == t then return w[2] end end
    return 'Type ' .. t
end

B['bm:wheeltype'] = function(r)
    local v = S.vehicle
    local cur = GetVehicleWheelType(v)
    local bike = GetVehicleClass(v) == 8
    local options = {}
    for _, w in ipairs(Data.wheelTypes) do
        if (w[1] == 6) == bike then
            options[#options + 1] = { title = w[2], icon = mark(w[1] == cur), iconColor = markColor(w[1] == cur), arrow = true,
                onSelect = function()
                    if w[1] ~= cur then
                        SetVehicleWheelType(v, w[1])
                        SetVehicleMod(v, 23, -1, false)
                    end
                    refresh('bm:rims:23')
                end }
        end
    end
    open('bm:wheeltype', 'Wheel Type', 'bm:wheels', options, r)
end

B['bm:smoke'] = function(r)
    local v = S.vehicle
    local on = IsToggleModOn(v, 20)
    local options = {
        { title = on and 'Tyre smoke on' or 'Tyre smoke off', icon = mark(on), iconColor = markColor(on),
            description = 'Select to turn ' .. (on and 'off' or 'on'),
            onSelect = function() ToggleVehicleMod(v, 20, not on); refresh('bm:smoke') end },
    }
    for _, c in ipairs(Data.lightColors) do
        options[#options + 1] = { title = c[1], icon = 'smog', iconColor = ('rgb(%d,%d,%d)'):format(c[2], c[3], c[4]),
            onSelect = function() ToggleVehicleMod(v, 20, true); SetVehicleTyreSmokeColor(v, c[2], c[3], c[4]); refresh('bm:smoke') end }
    end
    options[#options + 1] = { title = 'Custom colour', icon = 'eye-dropper', onSelect = function()
        dialog(function()
            local cr, cg, cb = hexInput('Tyre Smoke')
            if cr then ToggleVehicleMod(v, 20, true); SetVehicleTyreSmokeColor(v, cr, cg, cb) end
            if S then B['bm:smoke'](false) end
        end)
    end }
    open('bm:smoke', 'Tyre Smoke', 'bm:wheels', options, r)
end

B['bm:wheels'] = function(r)
    local v = S.vehicle
    local bike = GetVehicleClass(v) == 8
    modSlot('bm:rims:23', 'bm:wheels', 23, bike and 'Front Wheel' or 'Rims')
    if bike then modSlot('bm:rims:24', 'bm:wheels', 24, 'Rear Wheel') end
    local wheelId = colorMenus(TARGETS[4], 'bm:wheels', 'bm:wheels:')
    local customF = GetVehicleModVariation(v, 23)
    local options = {
        { title = 'Wheel Type', description = wheelTypeName(GetVehicleWheelType(v)), icon = 'list', arrow = true,
            onSelect = function() refresh('bm:wheeltype') end },
        { title = bike and 'Front Wheel' or 'Rims', description = modLabel(v, 23, GetVehicleMod(v, 23), 'Rim'),
            icon = 'circle-dot', arrow = true, onSelect = function() refresh('bm:rims:23') end },
    }
    if bike then
        options[#options + 1] = { title = 'Rear Wheel', description = modLabel(v, 24, GetVehicleMod(v, 24), 'Rim'),
            icon = 'circle-dot', arrow = true, onSelect = function() refresh('bm:rims:24') end }
    end
    options[#options + 1] = { title = 'Custom Tyres', icon = mark(customF), iconColor = markColor(customF),
        description = GetVehicleMod(v, 23) < 0 and 'Pick a rim first' or (customF and 'On · select to remove' or 'Off · select to fit'),
        disabled = GetVehicleMod(v, 23) < 0,
        onSelect = function()
            SetVehicleMod(v, 23, GetVehicleMod(v, 23), not customF)
            if bike then SetVehicleMod(v, 24, GetVehicleMod(v, 24), not customF) end
            refresh('bm:wheels')
        end }
    options[#options + 1] = { title = 'Wheel Colour', description = colorName(TARGETS[4].get(v)), icon = 'fill-drip',
        arrow = true, onSelect = function() refresh(wheelId) end }
    options[#options + 1] = { title = 'Tyre Smoke', description = IsToggleModOn(v, 20) and 'On' or 'Off', icon = 'smog',
        arrow = true, onSelect = function() refresh('bm:smoke') end }
    open('bm:wheels', 'Wheels', 'bm:root', options, r)
end

---------------------------------------------------------------------------------------------------
-- Lights
---------------------------------------------------------------------------------------------------
B['bm:xenon'] = function(r)
    local v = S.vehicle
    local on = IsToggleModOn(v, 22)
    local cur = GetVehicleXenonLightsColor(v)
    if cur == 255 then cur = -1 end
    local options = {
        { title = on and 'Xenon headlights on' or 'Xenon headlights off', icon = mark(on), iconColor = markColor(on),
            description = 'Select to turn ' .. (on and 'off' or 'on'),
            onSelect = function() ToggleVehicleMod(v, 22, not on); refresh('bm:xenon') end },
    }
    for _, c in ipairs(Data.xenon) do
        local sel = on and c[1] == cur
        options[#options + 1] = { title = c[2], icon = mark(sel), iconColor = markColor(sel),
            onSelect = function() ToggleVehicleMod(v, 22, true); SetVehicleXenonLightsColor(v, c[1]); refresh('bm:xenon') end }
    end
    open('bm:xenon', 'Xenon Headlights', 'bm:lights', options, r)
end

B['bm:neon'] = function(r)
    local v = S.vehicle
    local options = {}
    local all = true
    for _, side in ipairs(Data.neonSides) do
        local on = IsVehicleNeonLightEnabled(v, side[1])
        all = all and on
        options[#options + 1] = { title = side[2] .. ' neon', icon = mark(on), iconColor = markColor(on),
            description = on and 'On' or 'Off',
            onSelect = function() SetVehicleNeonLightEnabled(v, side[1], not on); refresh('bm:neon') end }
    end
    table.insert(options, 1, { title = all and 'Turn all off' or 'Turn all on', icon = 'power-off',
        onSelect = function()
            for _, side in ipairs(Data.neonSides) do SetVehicleNeonLightEnabled(v, side[1], not all) end
            refresh('bm:neon')
        end })
    for _, c in ipairs(Data.lightColors) do
        options[#options + 1] = { title = c[1], icon = 'lightbulb', iconColor = ('rgb(%d,%d,%d)'):format(c[2], c[3], c[4]),
            onSelect = function() SetVehicleNeonLightsColour(v, c[2], c[3], c[4]); refresh('bm:neon') end }
    end
    options[#options + 1] = { title = 'Custom colour', icon = 'eye-dropper', onSelect = function()
        dialog(function()
            local cr, cg, cb = hexInput('Neon')
            if cr then SetVehicleNeonLightsColour(v, cr, cg, cb) end
            if S then B['bm:neon'](false) end
        end)
    end }
    open('bm:neon', 'Neon', 'bm:lights', options, r)
end

B['bm:lights'] = function(r)
    local v = S.vehicle
    local neon = 0
    for _, side in ipairs(Data.neonSides) do if IsVehicleNeonLightEnabled(v, side[1]) then neon += 1 end end
    open('bm:lights', 'Lights', 'bm:root', {
        { title = 'Xenon Headlights', description = IsToggleModOn(v, 22) and 'On' or 'Off', icon = 'lightbulb', arrow = true,
            onSelect = function() refresh('bm:xenon') end },
        { title = 'Neon', description = neon == 0 and 'Off' or (neon .. ' of 4 sides on'), icon = 'wand-magic-sparkles',
            arrow = true, onSelect = function() refresh('bm:neon') end },
    }, r)
end

---------------------------------------------------------------------------------------------------
-- Liveries
---------------------------------------------------------------------------------------------------
local function liveryList(id, title, count, get, set, name)
    B[id] = function(r)
        local v = S.vehicle
        local cur = get(v)
        local options = {}
        for i = 0, count(v) - 1 do
            options[#options + 1] = { title = name(v, i), icon = mark(i == cur), iconColor = markColor(i == cur),
                onSelect = function() set(v, i); refresh(id) end }
        end
        open(id, title, 'bm:liveries', options, r)
    end
end

liveryList('bm:livery', 'Livery', GetVehicleLiveryCount, GetVehicleLivery, SetVehicleLivery, function(v, i)
    local label = GetLiveryName(v, i)
    local text = label and GetLabelText(label)
    return (text and text ~= 'NULL' and text ~= '') and text or ('Livery %d'):format(i + 1)
end)
liveryList('bm:roofLivery', 'Roof Livery', GetVehicleRoofLiveryCount, GetVehicleRoofLivery, SetVehicleRoofLivery,
    function(_, i) return ('Roof Livery %d'):format(i + 1) end)

B['bm:liveries'] = function(r)
    local v = S.vehicle
    local options = {}
    if GetNumVehicleMods(v, 48) > 0 then
        modSlot('bm:modLivery', 'bm:liveries', 48, 'Livery')
        options[#options + 1] = { title = 'Livery', description = modLabel(v, 48, GetVehicleMod(v, 48), 'Livery'),
            icon = 'paintbrush', arrow = true, onSelect = function() refresh('bm:modLivery') end }
    end
    if GetVehicleLiveryCount(v) > 0 then
        options[#options + 1] = { title = GetNumVehicleMods(v, 48) > 0 and 'Base Livery' or 'Livery',
            description = ('%d of %d'):format(GetVehicleLivery(v) + 1, GetVehicleLiveryCount(v)), icon = 'paintbrush',
            arrow = true, onSelect = function() refresh('bm:livery') end }
    end
    if GetVehicleRoofLiveryCount(v) > 0 then
        options[#options + 1] = { title = 'Roof Livery',
            description = ('%d of %d'):format(GetVehicleRoofLivery(v) + 1, GetVehicleRoofLiveryCount(v)), icon = 'paintbrush',
            arrow = true, onSelect = function() refresh('bm:roofLivery') end }
    end
    if #options == 0 then options[1] = { title = 'No liveries for this vehicle', readOnly = true, icon = 'circle-info' } end
    open('bm:liveries', 'Liveries', 'bm:root', options, r)
end

---------------------------------------------------------------------------------------------------
-- Extras, windows & plate, doors
---------------------------------------------------------------------------------------------------
B['bm:extras'] = function(r)
    local v = S.vehicle
    local options = {}
    for i = 0, 20 do
        if DoesExtraExist(v, i) then
            local on = IsVehicleExtraTurnedOn(v, i)
            options[#options + 1] = { title = ('Extra %d'):format(i), icon = mark(on), iconColor = markColor(on),
                description = on and 'On · select to remove' or 'Off · select to fit',
                onSelect = function()
                    -- turning an extra on/off can repair the body, so keep the damage as it was
                    local body, engine = GetVehicleBodyHealth(v), GetVehicleEngineHealth(v)
                    SetVehicleExtra(v, i, on) -- 2nd argument is "disable"
                    SetVehicleBodyHealth(v, body); SetVehicleEngineHealth(v, engine)
                    refresh('bm:extras')
                end }
        end
    end
    if #options == 0 then options[1] = { title = 'No extras for this vehicle', readOnly = true, icon = 'circle-info' } end
    open('bm:extras', 'Extras', 'bm:root', options, r)
end

local function pickList(id, title, parent, list, get, set)
    B[id] = function(r)
        local v = S.vehicle
        local cur = get(v)
        local options = {}
        for _, item in ipairs(list) do
            options[#options + 1] = { title = item[2], icon = mark(item[1] == cur), iconColor = markColor(item[1] == cur),
                onSelect = function() set(v, item[1]); refresh(id) end }
        end
        open(id, title, parent, options, r)
    end
end

pickList('bm:tint', 'Window Tint', 'bm:windows', Data.tints, function(v)
    local t = GetVehicleWindowTint(v)
    return t == -1 and 0 or t
end, SetVehicleWindowTint)
pickList('bm:plate', 'Plate Style', 'bm:windows', Data.plates, GetVehicleNumberPlateTextIndex, SetVehicleNumberPlateTextIndex)

local function nameIn(list, value)
    for _, item in ipairs(list) do if item[1] == value then return item[2] end end
    return tostring(value)
end

B['bm:windows'] = function(r)
    local v = S.vehicle
    local tint = GetVehicleWindowTint(v)
    open('bm:windows', 'Windows & Plate', 'bm:root', {
        { title = 'Window Tint', description = nameIn(Data.tints, tint == -1 and 0 or tint), icon = 'car-rear', arrow = true,
            onSelect = function() refresh('bm:tint') end },
        { title = 'Plate Style', description = nameIn(Data.plates, GetVehicleNumberPlateTextIndex(v)), icon = 'id-card',
            arrow = true, onSelect = function() refresh('bm:plate') end },
    }, r)
end

B['bm:doors'] = function(r)
    local v = S.vehicle
    local options = {
        { title = 'Close everything', icon = 'door-closed', onSelect = function()
            SetVehicleDoorsShut(v, false); refresh('bm:doors') end },
    }
    for _, d in ipairs(Data.doors) do
        if GetIsDoorValid(v, d[1]) then
            local isOpen = GetVehicleDoorAngleRatio(v, d[1]) > 0.05
            options[#options + 1] = { title = d[2], description = isOpen and 'Open' or 'Closed',
                icon = isOpen and 'door-open' or 'door-closed', onSelect = function()
                    if isOpen then SetVehicleDoorShut(v, d[1], false) else SetVehicleDoorOpen(v, d[1], false, false) end
                    refresh('bm:doors')
                end }
        end
    end
    open('bm:doors', 'Doors', 'bm:root', options, r)
end

---------------------------------------------------------------------------------------------------
-- Session
---------------------------------------------------------------------------------------------------
local function revert()
    local v = S.vehicle
    if not DoesEntityExist(v) then return end
    -- a custom RGB colour stays on top of the colour index unless it's cleared first
    if type(S.before.color1) ~= 'table' then ClearVehicleCustomPrimaryColour(v) end
    if type(S.before.color2) ~= 'table' then ClearVehicleCustomSecondaryColour(v) end
    -- only the mods go back: fuel, damage and dirt stay as they are now
    local props = {}
    for k, val in pairs(S.before) do if Mods.category(k) then props[k] = val end end
    local body, engine = GetVehicleBodyHealth(v), GetVehicleEngineHealth(v)
    lib.setVehicleProperties(v, props)
    SetVehicleBodyHealth(v, body); SetVehicleEngineHealth(v, engine) -- extras can repair the body
end

local function close()
    local v = S.vehicle
    if DoesEntityExist(v) then
        SetVehicleDoorsShut(v, false)
        FreezeEntityPosition(v, false)
    end
    Camera.stop()
    S = nil
    if Hud then Hud.set(true, 'customize') end -- client/hud.lua missing (resource not refreshed): carry on without it
end

function Customize.active() return S ~= nil end

---@param keep? boolean true = save, false = discard, nil = the menu was closed (ask)
function Customize.finish(keep)
    if not S or S.finishing then return end
    S.finishing = true
    UI.hideMenu()
    local v = S.vehicle
    local after = DoesEntityExist(v) and lib.getVehicleProperties(v) or nil
    local changed = after and Mods.changed(S.before, after) or {}
    local price = Mods.customizeFee(S.ctx, changed)

    if #changed == 0 then return close() end

    if keep == nil then
        keep = UI.confirm({ header = 'Keep your changes?', icon = 'wrench', confirm = 'Keep', cancel = 'Discard',
            content = ('%d change%s · %s'):format(#changed, #changed == 1 and '' or 's', price > 0 and money(price) or 'free') })
    elseif keep and price > 0 then
        keep = UI.confirm({ header = 'Pay for your changes?', icon = 'wrench', confirm = 'Pay ' .. money(price), cancel = 'Back',
            content = ('%d change%s for %s.'):format(#changed, #changed == 1 and '' or 's', money(price)) })
        if not keep then -- back to the menu, nothing lost
            S.finishing = false
            return B['bm:root'](false)
        end
    end

    if keep then
        local ok, paid, saved = lib.callback.await(RES .. ':save', false, S.where, NetworkGetNetworkIdFromEntity(v), S.before, after)
        if ok then
            UI.notify({ type = 'success', title = 'Blaze Mechanic',
                description = ('Changes kept%s.%s'):format(paid and paid > 0 and (' for ' .. money(paid)) or '',
                    saved and ' Saved to your vehicle.' or '') })
        else
            revert()
            UI.notify({ type = 'error', title = 'Blaze Mechanic', description = (paid or 'Couldn\'t save.') .. ' Changes undone.' })
        end
    else
        revert()
        UI.notify({ type = 'inform', title = 'Blaze Mechanic', description = 'Changes discarded.' })
    end
    close()
end

---@param where 'command'|number
---@param ctx table from the server
---@param vehicle number
function Customize.start(where, ctx, vehicle)
    if S then return end
    S = { where = where, ctx = ctx, vehicle = vehicle, before = lib.getVehicleProperties(vehicle), lastShow = 0 }
    SetVehicleModKit(vehicle, 0)
    FreezeEntityPosition(vehicle, true)
    Camera.start(vehicle)
    if Hud then Hud.set(false, 'customize') end -- client/hud.lua missing (resource not refreshed): carry on without it
    B['bm:root'](false)

    CreateThread(function()
        while S and S.vehicle == vehicle do
            if not DoesEntityExist(vehicle) or GetVehiclePedIsIn(cache.ped, false) ~= vehicle or IsEntityDead(cache.ped) then
                UI.hideMenu()
                S.finishing = true
                revert()
                close()
                UI.notify({ type = 'error', title = 'Blaze Mechanic', description = 'You left the vehicle, changes undone.' })
                break
            end
            Wait(250)
        end
    end)
end


AddEventHandler('onResourceStop', function(name)
    if name == RES and S then S.finishing = true; revert(); close() end
end)
