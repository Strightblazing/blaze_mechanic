-- Shops and car washes on the map. The list comes from the server (config.lua defaults plus what the creator
-- saved) and is rebuilt live whenever it changes. Two ways to use a shop:
--   zone: drive in and press E (works on the vehicle you're driving)
--   prop: a prop (tool chest, bucket...) you target on foot; it works on the nearest vehicle parked in the area.
--         Uses ox_target when it runs, otherwise [E] next to the prop. Driving into the area also shows the
--         [E] prompt, so you can use it from inside the vehicle.
local RES = GetCurrentResourceName()

ShopList = {}
local points, blips, props, prompt = {}, {}, {}, nil

local function setPrompt(text, icon)
    if prompt == text then return end
    prompt = text
    UI.textUI(text or false, text and { icon = icon or 'wrench' } or nil)
end

local function useTarget() return GetResourceState('ox_target') == 'started' end

local function clear()
    for _, p in pairs(points) do p:remove() end
    for _, b in pairs(blips) do RemoveBlip(b) end
    for _, obj in pairs(props) do
        if DoesEntityExist(obj) then
            if useTarget() then pcall(function() exports.ox_target:removeLocalEntity(obj) end) end
            DeleteEntity(obj)
        end
    end
    points, blips, props = {}, {}, {}
    if prompt then setPrompt(nil) end
end

local function actionLabel(shop)
    return (shop.mode == 'carwash' and 'Wash vehicle · ' or 'Mechanic · ') .. shop.label
end

--- Prop shops: work on the car parked in the area
local function useProp(key, shop)
    local v = Mechanic.vehicleAt(shop)
    if not v then
        return UI.notify({ type = 'error', title = 'Blaze Mechanic', description = 'Park a vehicle in the shop area first.' })
    end
    if shop.emergencyOnly and not Mechanic.isEmergency(v) then
        return UI.notify({ type = 'error', title = 'Blaze Mechanic', description = shop.label .. ' only works on emergency vehicles.' })
    end
    Mechanic.open(key, v)
end

local function spawnProp(key, shop)
    local p = shop.prop
    local model = joaat(p.model)
    if not IsModelInCdimage(model) then
        return print(('^3[%s]^7 Shop "%s": prop model %s doesn\'t exist.'):format(RES, shop.label, p.model))
    end
    lib.requestModel(model, 5000)
    local c = p.coords or shop.coords
    local obj = CreateObject(model, c.x, c.y, c.z, false, false, false)
    SetEntityHeading(obj, p.heading or 0.0)
    PlaceObjectOnGroundProperly(obj)
    FreezeEntityPosition(obj, true)
    SetEntityInvincible(obj, true)
    SetModelAsNoLongerNeeded(model)
    props[key] = obj

    if useTarget() then
        exports.ox_target:addLocalEntity(obj, {
            {
                name = 'blaze_mechanic_' .. key, label = actionLabel(shop), distance = 2.5,
                icon = shop.mode == 'carwash' and 'fas fa-soap' or 'fas fa-wrench',
                canInteract = function() return not Mechanic.busy() and not cache.vehicle end,
                onSelect = function() useProp(key, shop) end,
            },
        })
    else
        -- no ox_target: [E] when you stand next to the prop
        local text = '[E] ' .. actionLabel(shop)
        points[key .. ':prop'] = lib.points.new({
            coords = vec3(c.x, c.y, c.z), distance = 2.0,
            onExit = function() if prompt == text then setPrompt(nil) end end,
            nearby = function()
                if Mechanic.busy() or IsNuiFocused() or cache.vehicle then
                    if prompt == text then setPrompt(nil) end
                    return
                end
                setPrompt(text, shop.mode == 'carwash' and 'soap' or 'wrench')
                if IsControlJustReleased(0, Config.InteractKey or 38) then
                    setPrompt(nil)
                    useProp(key, shop)
                end
            end,
        })
    end
end

local function build(shops)
    clear()
    ShopList = shops or {}
    for key, shop in pairs(ShopList) do
        local coords = vec3(shop.coords.x, shop.coords.y, shop.coords.z)
        if shop.blip then
            local b = AddBlipForCoord(coords.x, coords.y, coords.z)
            SetBlipSprite(b, shop.blip.sprite or 72)
            SetBlipColour(b, shop.blip.color or 47)
            SetBlipScale(b, shop.blip.scale or 0.7)
            SetBlipAsShortRange(b, true)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentSubstringPlayerName(shop.label)
            EndTextCommandSetBlipName(b)
            blips[key] = b
        end

        if shop.interact == 'prop' and shop.prop then
            -- only spawn the prop when someone is close (it's a local object)
            points[key .. ':near'] = lib.points.new({
                coords = vec3((shop.prop.coords or coords).x, (shop.prop.coords or coords).y, (shop.prop.coords or coords).z),
                distance = 80.0,
                onEnter = function() if not props[key] then spawnProp(key, shop) end end,
                onExit = function()
                    local obj = props[key]
                    if obj and DoesEntityExist(obj) then
                        if useTarget() then pcall(function() exports.ox_target:removeLocalEntity(obj) end) end
                        DeleteEntity(obj)
                    end
                    props[key] = nil
                    if points[key .. ':prop'] then points[key .. ':prop']:remove() points[key .. ':prop'] = nil end
                end,
            })
        end

        -- every bay (prop bays too): drive in and press E without getting out
        do
            local carwash = shop.mode == 'carwash'
            local text = ('[E] %s%s'):format(carwash and 'Wash vehicle · ' or '', shop.label)
            points[key] = lib.points.new({
                coords = coords,
                distance = math.max(shop.radius or 6.0, Config.VehicleRange or 15.0),
                onExit = function() if prompt == text then setPrompt(nil) end end,
                nearby = function()
                    local v = Mechanic.drivenVehicle()
                    if Mechanic.busy() or IsNuiFocused() or not v or (shop.emergencyOnly and not Mechanic.isEmergency(v)) then
                        -- only clear our own prompt (the on-foot prop prompt may be showing)
                        if prompt == text then setPrompt(nil) end
                        return
                    end
                    setPrompt(text, carwash and 'soap' or 'wrench')
                    if IsControlJustReleased(0, Config.InteractKey or 38) then
                        setPrompt(nil)
                        Mechanic.open(key)
                    end
                end,
            })
        end
    end
end

RegisterNetEvent(RES .. ':shops', function(shops) build(shops) end)

CreateThread(function()
    build(lib.callback.await(RES .. ':shops', false))
end)

AddEventHandler('onResourceStop', function(name)
    if name == RES then clear() end
end)
