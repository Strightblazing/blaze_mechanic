--[[
    blaze_mechanic · server/builder.lua
    /mechanicbuilder (admins: Config.AdminAce). The menus run on the client (client/builder.lua); the server
    checks the admin again on every call and saves to the database. Changes apply live, no restart.
]]
local RES = GetCurrentResourceName()

--- Everything the creator needs, or false when the player isn't an admin
lib.callback.register(RES .. ':builder:data', function(src)
    if not (Config.Builder and Config.Builder.enabled) or not IsMechanicAdmin(src) then return false end
    local jobs = {}
    for name, job in pairs(exports.qbx_core:GetJobs() or {}) do
        if name ~= 'unemployed' then jobs[#jobs + 1] = { value = name, label = ('%s (%s)'):format(job.label or name, name) } end
    end
    table.sort(jobs, function(a, b) return a.label < b.label end)
    return { shops = Shops, jobs = jobs }
end)

lib.callback.register(RES .. ':builder:save', function(src, key, raw)
    if not IsMechanicAdmin(src) then return false, 'Admins only.' end
    if key ~= nil and (type(key) ~= 'string' or #key > 16) then return false, 'Bad shop key.' end
    local shop = NormalizeShop(raw)
    if not shop then return false, 'That shop has no place set.' end
    local isNew = key == nil or Shops[key] == nil
    key = SaveShop(key, shop)
    Logs.log('builder', src, ('%s %s %s "%s".'):format(Logs.who(src), isNew and 'created' or 'edited',
        shop.mode == 'carwash' and 'car wash' or 'shop', shop.label), {
        Shop = shop.label, Key = key, Type = shop.mode == 'carwash' and 'Car wash' or 'Mechanic shop',
        Coords = ('%.1f, %.1f, %.1f'):format(shop.coords.x, shop.coords.y, shop.coords.z),
    })
    return true, key
end)

lib.callback.register(RES .. ':builder:delete', function(src, key)
    if not IsMechanicAdmin(src) or type(key) ~= 'string' or not Shops[key] then return false end
    local label = Shops[key].label
    DeleteShop(key)
    Logs.log('builder', src, ('%s deleted "%s".'):format(Logs.who(src), label), { Shop = label, Key = key })
    return true
end)

lib.callback.register(RES .. ':builder:restore', function(src)
    if not IsMechanicAdmin(src) then return false end
    RestoreDefaultShops()
    Logs.log('builder', src, ('%s restored the default shops from config.lua.'):format(Logs.who(src)))
    return true
end)
