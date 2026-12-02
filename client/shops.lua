-- Shops and car washes on the map: blip + drive in and press E. The list comes from the server
-- (config.lua defaults plus what the creator saved) and is rebuilt live whenever it changes.
local RES = GetCurrentResourceName()

ShopList = {}
local points, blips, prompt = {}, {}, nil

local function setPrompt(text, icon)
    if prompt == text then return end
    prompt = text
    UI.textUI(text or false, text and { icon = icon or 'wrench' } or nil)
end

local function clear()
    for _, p in pairs(points) do p:remove() end
    for _, b in pairs(blips) do RemoveBlip(b) end
    points, blips = {}, {}
    if prompt then setPrompt(nil) end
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

        local carwash = shop.mode == 'carwash'
        points[key] = lib.points.new({
            coords = coords,
            distance = shop.radius or 6.0,
            onExit = function() if prompt then setPrompt(nil) end end,
            nearby = function()
                if Mechanic.busy() or IsNuiFocused() or not Mechanic.drivenVehicle() then
                    if prompt then setPrompt(nil) end
                    return
                end
                setPrompt(('[E] %s%s'):format(carwash and 'Wash vehicle · ' or '', shop.label), carwash and 'soap' or 'wrench')
                if IsControlJustReleased(0, Config.InteractKey or 38) then
                    setPrompt(nil)
                    Mechanic.open(key)
                end
            end,
        })
    end
end

RegisterNetEvent(RES .. ':shops', function(shops) build(shops) end)

CreateThread(function()
    build(lib.callback.await(RES .. ':shops', false))
end)

AddEventHandler('onResourceStop', function(name)
    if name == RES then clear() end
end)
