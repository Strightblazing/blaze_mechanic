--[[
    blaze_mechanic · client/hud.lua
    Hides your HUD while you customize (and, if you want, while a wash or repair runs). Config.Hud picks HOW,
    checked in this order:
      1. toggle  = your own function, called with true (show) / false (hide)
      2. Blaze Boss Menu running + shareWithBossMenu: its HideHud export (one shared switch, nothing fights)
      3. resource + export = your HUD resource's show/hide export, called with true / false
      4. none of those: only the minimap is hidden
]]

Hud = {}

local RES = GetCurrentResourceName()
local H = Config.Hud or {}
local hidden, shown = {}, true

local function apply(visible)
    if type(H.toggle) == 'function' then
        local ok, err = pcall(H.toggle, visible)
        if not ok then print(('^3[%s]^7 Config.Hud.toggle failed: %s'):format(RES, err)) end
        return
    end
    if H.shareWithBossMenu ~= false and GetResourceState('blaze_bossmenu') == 'started' then
        if pcall(function() exports.blaze_bossmenu:HideHud(not visible, RES) end) then return end
    end
    local res = H.resource or ''
    if res ~= '' and GetResourceState(res) == 'started' then
        local ok, err = pcall(function() exports[res][H.export or 'setHudVisible'](nil, visible) end)
        if ok then return end
        print(('^3[%s]^7 Config.Hud: %s:%s failed (%s). Hiding the minimap only.'):format(RES, res, H.export, err))
    end
    DisplayRadar(visible)
end

--- Siren controller (Config.Hud.lvc, e.g. Blaze LVC): hide / show its siren box through its SetHudHidden export,
--- without changing the player's own setting. Returns true when the export did it.
local function sirenBox(visible)
    local res = H.lvc
    if not res or res == '' or GetResourceState(res) ~= 'started' then return false end
    return pcall(function() exports[res]:SetHudHidden(not visible) end)
end

--- Show / hide the HUD for a reason ('customize' or 'work'); it comes back once no reason wants it hidden
function Hud.set(visible, reason)
    if H.enabled == false then return end
    if reason == 'customize' and H.hideWhileCustomizing == false then return end
    if reason == 'work' and not H.hideWhileWorking then return end
    hidden[reason] = (not visible) or nil
    local show = next(hidden) == nil
    if show == shown then return end
    shown = show
    apply(show)
    local handled = sirenBox(show)
    if not show and not handled and H.hideGameHud ~= false then
        -- hide the game's own HUD every frame too. Luxart Vehicle Control (LVC) and other HUDs that follow
        -- the game's HUD hide themselves while it's hidden, and come back on their own afterwards.
        CreateThread(function()
            while not shown do
                HideHudAndRadarThisFrame()
                Wait(0)
            end
        end)
    end
end

AddEventHandler('onResourceStop', function(name)
    if name == RES and not shown then apply(true) sirenBox(true) end
end)
