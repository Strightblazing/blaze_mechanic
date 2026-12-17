-- Blaze Mechanic server: who may use the menu, what it costs, and saving mods to owned vehicles.
-- Every action is checked here again (the client can't skip paying or open a locked spot).
local RES = GetCurrentResourceName()

local isAdmin = IsMechanicAdmin -- server/shops.lua

--- true when the player has one of the jobs (or jobs is false = anyone)
local function hasJob(src, jobs, onDuty)
    if not jobs then return true end
    local player = exports.qbx_core:GetPlayer(src)
    local job = player and player.PlayerData.job
    if not job then return false end
    local min = jobs[job.name]
    if min == nil then return false end
    if (job.grade and job.grade.level or 0) < min then return false end
    if onDuty and not job.onduty then return false end
    return true
end

--- What this player may do from 'command', 'admin' or a shop key ('d1', 'c1700000000'). nil + reason when they can't.
---@return table|nil ctx { label, free, multiplier, prices, options }, string? reason
local function context(src, where)
    local admin = isAdmin(src)
    if where == 'admin' then
        local a = Config.AdminCommand
        if not a or not a.enabled then return nil, 'The admin mechanic command is turned off.' end
        if not admin then return nil, 'Only admins can use that.' end
        return { label = 'Mechanic (Admin)', free = a.free ~= false, multiplier = 1.0,
            options = { customize = true, repair = true, clean = true } }
    end
    if where == 'fleet' then
        -- a job garage's fleet vehicle (Blaze Garages marks it 'blazeFleet' with its job): customize it right after
        -- taking it out, only while driving one of your own job's fleet vehicles
        local f = Config.Fleet
        if not f or not f.enabled then return nil, 'Fleet customizing is turned off.' end
        local veh = GetVehiclePedIsIn(GetPlayerPed(src), false)
        local info = veh ~= 0 and Entity(veh).state.blazeFleet
        if not info then return nil, 'That isn\'t a fleet vehicle.' end
        local player = exports.qbx_core:GetPlayer(src)
        local job = player and player.PlayerData.job
        if not admin and (not job or job.name ~= info.job) then return nil, 'That fleet vehicle belongs to another job.' end
        return { label = 'Fleet Vehicle', free = f.free ~= false, multiplier = 1.0, options = { customize = true, repair = false, clean = false } }
    end
    if where == 'command' then
        local c = Config.Command
        if not c or not c.enabled then return nil, 'The mechanic command is turned off.' end
        if not admin and not hasJob(src, c.jobs, c.onDuty) then return nil, 'You can\'t use the mechanic menu here.' end
        return { label = 'Mechanic', free = c.free == true, multiplier = 1.0, options = c.options or {} }
    end

    local loc = type(where) == 'string' and Shops[where]
    if not loc then return nil, 'Unknown mechanic spot.' end
    local ped = GetPlayerPed(src)
    local pos = GetEntityCoords(ped)
    local range = math.max(loc.radius or 6.0, Config.VehicleRange or 15.0)
    local nearProp = loc.prop and #(pos - loc.prop.coords) < range + 5.0
    if not nearProp and #(pos - loc.coords) > range + 10.0 then
        return nil, 'You are too far from ' .. loc.label .. '.'
    end
    if not admin and not hasJob(src, loc.jobs, loc.onDuty) then
        return nil, loc.label .. ' only works on vehicles for its own staff.'
    end
    -- a car wash only washes
    local options = loc.mode == 'carwash' and { customize = false, repair = false, clean = true }
        or loc.options or { customize = true, repair = true, clean = true }
    return { label = loc.label, free = loc.free == true, multiplier = loc.priceMultiplier or 1.0, prices = loc.prices, mode = loc.mode, options = options,
        emergencyOnly = loc.emergencyOnly, interact = loc.interact, coords = loc.coords, radius = loc.radius }
end

--- Take money: Config.Payment first, the other account if it's short. true when paid (or free).
local function pay(src, amount, reason)
    if amount <= 0 then return true end
    local player = exports.qbx_core:GetPlayer(src)
    if not player then return false end
    local first = Config.Payment == 'cash' and 'cash' or 'bank'
    local second = first == 'cash' and 'bank' or 'cash'
    for _, account in ipairs({ first, second }) do
        if (player.PlayerData.money[account] or 0) >= amount then
            return player.Functions.RemoveMoney(account, amount, reason) ~= false
        end
    end
    return false
end

local function placeName(where)
    if where == 'command' then return '/' .. ((Config.Command and Config.Command.name) or 'mechanic') end
    if where == 'admin' then return '/' .. ((Config.AdminCommand and Config.AdminCommand.name) or 'mechanicadmin') end
    local loc = type(where) == 'string' and Shops[where]
    return loc and loc.label or tostring(where)
end

--- The plate of the vehicle the player is in, or of netId (a vehicle worked on from outside)
local function plateOf(src, netId)
    local v = netId and NetworkGetEntityFromNetworkId(netId) or 0
    if v == 0 or not DoesEntityExist(v) then v = GetVehiclePedIsIn(GetPlayerPed(src), false) end
    return v ~= 0 and (GetVehicleNumberPlateText(v):gsub('^%s+', ''):gsub('%s+$', '')) or 'none'
end

local function money(n) return ('$%d'):format(n or 0) end

lib.callback.register(RES .. ':access', function(src, where)
    local ctx, reason = context(src, where)
    if not ctx then
        Logs.log('denied', src, ('%s was turned away at %s.'):format(Logs.who(src), placeName(where)),
            { Place = placeName(where), Reason = reason or '?', Plate = plateOf(src) })
        return false, reason
    end
    return ctx
end)

--- Repair or clean: returns true when paid (the client then does the work)
lib.callback.register(RES .. ':service', function(src, where, kind, netId)
    local ctx, reason = context(src, where)
    if not ctx then return false, reason end
    if kind ~= 'repair' and kind ~= 'clean' then return false, 'Unknown service.' end
    if ctx.options[kind] == false then return false, 'That isn\'t offered here.' end
    if netId then -- worked on from outside (prop shops): the vehicle must be right there
        local v = NetworkGetEntityFromNetworkId(netId)
        if not v or v == 0 or not DoesEntityExist(v) or #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(v)) > 12.0 then
            return false, 'The vehicle isn\'t close enough.'
        end
    end
    local price = Mods.serviceFee(ctx, kind)
    if not pay(src, price, 'blaze-mechanic-' .. kind) then
        return false, ('You need $%d for that.'):format(price)
    end
    Logs.log(kind, src, ('%s %s a vehicle at %s.'):format(Logs.who(src), kind == 'repair' and 'repaired' or 'washed', placeName(where)),
        { Place = placeName(where), Plate = plateOf(src, netId), Price = price > 0 and money(price) or 'free' })
    return true, price
end)

--- Finish customizing: pay for what changed and save it to the garage when the vehicle is owned
lib.callback.register(RES .. ':save', function(src, where, netId, before, after)
    local ctx, reason = context(src, where)
    if not ctx then return false, reason end
    if ctx.options.customize == false then return false, 'Customizing isn\'t offered here.' end
    if type(before) ~= 'table' or type(after) ~= 'table' then return false, 'Nothing to save.' end

    local vehicle = NetworkGetEntityFromNetworkId(netId or 0)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then return false, 'Vehicle not found.' end
    if GetVehiclePedIsIn(GetPlayerPed(src), false) ~= vehicle then return false, 'You must be in the vehicle.' end

    local changed = Mods.changed(before, after)
    if #changed == 0 then return true, 0, false end
    local price = Mods.customizeFee(ctx, changed)
    if not pay(src, price, 'blaze-mechanic-customize') then
        return false, ('You need $%d for these changes.'):format(price)
    end

    local saved = false
    if Config.SaveToGarage and GetResourceState('qbx_vehicles') == 'started' then
        after.plate = GetVehicleNumberPlateText(vehicle) -- never let the menu change the plate in the database
        local ok = pcall(function() saved = exports.qbx_vehicles:SaveVehicle(vehicle, { props = after }) end)
        saved = ok and saved == true
    end
    Logs.log('customize', src, ('%s customized a vehicle at %s (%d change%s).'):format(Logs.who(src), placeName(where),
        #changed, #changed == 1 and '' or 's'), {
        Place = placeName(where), Plate = plateOf(src), Price = price > 0 and money(price) or 'free',
        ['Saved to garage'] = saved and 'yes' or 'no (not owned)', Changes = table.concat(changed, ', '),
    })
    return true, price, saved
end)

