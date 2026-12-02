-- Logging: who repaired, cleaned or customized which vehicle, for how much, and who was turned away.
-- Destinations (config.lua > Config.Logs):
--   ox_lib logger : whatever the server set up for ox_lib (Datadog, Fivemanage, Grafana Loki) via the ox:logger convar
--   Discord       : a webhook; put its URL in server.cfg, not in the config, so it never ends up in a public repo:
--                   set blaze_mechanic_webhook "https://discord.com/api/webhooks/..."
--   console       : prints to the server console (handy while testing)
-- Same as Blaze Medical's logs.
local RES = GetCurrentResourceName()
local cfg = Config.Logs or {}
local events = cfg.events or {}

Logs = {}

local COLOURS = { -- Discord embed colours per kind of event
    repair = 0xF0A93B, clean = 0x2DD4BF, customize = 0x5AA9FF, denied = 0xE5484D, builder = 0x8F99A5,
}

-- "Steven Blaze (ABC12345) [12]"
function Logs.who(src)
    if not src then return 'system' end
    local p = exports.qbx_core:GetPlayer(src)
    if not p then return ('id %s'):format(src) end
    local c = p.PlayerData.charinfo or {}
    return ('%s %s (%s) [%s]'):format(c.firstname or '?', c.lastname or '?', p.PlayerData.citizenid or '?', src)
end

---------------------------------------------------------------------------
-- Discord: batched so a busy server never hits Discord's rate limit
---------------------------------------------------------------------------
local webhook = GetConvar(cfg.discord and cfg.discord.convar or 'blaze_mechanic_webhook', '')
local queue, sending = {}, false
local function flush()
    if sending or #queue == 0 or webhook == '' then return end
    sending = true
    local batch = {}
    for i = 1, math.min(10, #queue) do batch[i] = table.remove(queue, 1) end -- Discord allows 10 embeds per message
    PerformHttpRequest(webhook, function(status)
        sending = false
        if status == 429 then -- rate limited: put them back and wait
            for i = #batch, 1, -1 do table.insert(queue, 1, batch[i]) end
        elseif status and (status < 200 or status >= 300) then
            print(('^3[%s]^7 Discord log failed (HTTP %s). Check the blaze_mechanic_webhook convar.'):format(RES, status))
        end
    end, 'POST', json.encode({ username = (cfg.discord and cfg.discord.name) or 'Blaze Mechanic', embeds = batch }),
        { ['Content-Type'] = 'application/json' })
end
CreateThread(function()
    while true do
        Wait(((cfg.discord and cfg.discord.intervalSeconds) or 3) * 1000)
        flush()
        if #queue > 200 then -- something is badly wrong (bad webhook?): don't grow forever
            for _ = 1, #queue - 200 do table.remove(queue, 1) end
        end
    end
end)

---------------------------------------------------------------------------
--- Log one event.
--- @param event string   one of the keys in Config.Logs.events (repair, clean, customize, denied)
--- @param src number?    the player who did it (nil = system)
--- @param message string what happened, in plain words
--- @param fields table?  extra details: { Plate = 'ABC 123', Price = '$250' }
---------------------------------------------------------------------------
function Logs.log(event, src, message, fields)
    if cfg.enabled == false or events[event] == false then return end
    fields = fields or {}

    if cfg.oxLogger ~= false and lib.logger then
        local tags = {}
        for k, v in pairs(fields) do tags[#tags + 1] = ('%s:%s'):format(tostring(k):lower():gsub('%s+', '_'), tostring(v)) end
        pcall(lib.logger, src or 0, 'blaze_mechanic:' .. event, message, table.unpack(tags))
    end

    if cfg.console then
        local extra = {}
        for k, v in pairs(fields) do extra[#extra + 1] = ('%s=%s'):format(k, tostring(v)) end
        print(('^5[blaze_mechanic:%s]^7 %s %s'):format(event, message, #extra > 0 and ('(' .. table.concat(extra, ', ') .. ')') or ''))
    end

    if cfg.discord and cfg.discord.enabled and webhook ~= '' then
        local embedFields = {}
        for k, v in pairs(fields) do
            embedFields[#embedFields + 1] = { name = tostring(k), value = tostring(v):sub(1, 1000), inline = true }
        end
        queue[#queue + 1] = {
            -- every Discord log starts with the system's name, e.g. 'Blaze Mechanic · Repair'
            title = ('Blaze Mechanic · %s'):format((event:gsub('^%l', string.upper))), description = message:sub(1, 2000),
            color = COLOURS[event] or 0x8F99A5, fields = embedFields,
            footer = { text = 'Blaze Mechanic' }, timestamp = os.date('!%Y-%m-%dT%H:%M:%SZ'),
        }
    end
end

if cfg.discord and cfg.discord.enabled and webhook == '' then
    print(('^3[%s]^7 Discord logging is on, but no webhook is set. Add to server.cfg: set blaze_mechanic_webhook "https://discord.com/api/webhooks/..."'):format(RES))
end
