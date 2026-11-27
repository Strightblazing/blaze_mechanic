-- Customize camera: shows the vehicle while the mod menu is open, and a free mode to look around.
--   Camera.start(vehicle)   camera on, looking at the front corner of the car
--   Camera.free(onDone)     hide-the-menu mode: drag to turn, scroll to zoom, Space doors, V inside view,
--                           Enter / Backspace / ESC back (onDone is called). The camera stays where you left it.
--   Camera.stop()           back to the normal game camera
-- The orbit maths follows the drag camera in qbx_customs (Qbox, GPL-3.0).
Camera = {}

local cfg = Config.Camera or {}
local cam, running, freeMode, inside = nil, false, false, false
local vehicle, yaw, pitch, radius, minRadius, maxRadius = nil, 0.0, 12.0, 6.0, 3.0, 12.0
local savedViewMode

local function place()
    if not cam or not DoesEntityExist(vehicle) then return end
    local c = GetEntityCoords(vehicle)
    local cp = math.cos(math.rad(pitch))
    SetCamCoord(cam,
        c.x + math.cos(math.rad(yaw)) * cp * radius,
        c.y + math.sin(math.rad(yaw)) * cp * radius,
        c.z + math.sin(math.rad(pitch)) * radius)
    PointCamAtCoord(cam, c.x, c.y, c.z + 0.3)
end

function Camera.enabled() return cfg.enabled ~= false end
function Camera.active() return running end

function Camera.start(v)
    if not Camera.enabled() or running then return end
    vehicle = v
    local min, max = GetModelDimensions(GetEntityModel(v))
    local size = #(max - min)
    minRadius = math.max(2.0, size * 0.45)
    maxRadius = math.max(minRadius + 2.0, size * 2.2)
    radius = lib.math.clamp(size * 0.95, minRadius, maxRadius)
    -- the car points along heading + 90 degrees in world angles: start at its front left corner
    yaw, pitch = GetEntityHeading(v) + 90.0 + 40.0, 12.0

    cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    SetCamFov(cam, cfg.fov or 50.0)
    place()
    RenderScriptCams(true, true, 600, true, false)
    running = true
    CreateThread(function()
        while running do
            place()
            Wait(0)
        end
    end)
end

local function setInside(on)
    if on == inside then return end
    inside = on
    if on then
        savedViewMode = GetCamViewModeForContext(1)
        SetCamViewModeForContext(1, 4) -- first person in the vehicle
        RenderScriptCams(false, false, 0, true, false)
    else
        SetCamViewModeForContext(1, savedViewMode or 1)
        RenderScriptCams(true, false, 0, true, false)
    end
end

local function toggleDoors()
    local anyOpen = false
    for i = 0, 5 do
        if GetIsDoorValid(vehicle, i) and GetVehicleDoorAngleRatio(vehicle, i) > 0.05 then anyOpen = true break end
    end
    for i = 0, 5 do
        if GetIsDoorValid(vehicle, i) then
            if anyOpen then SetVehicleDoorShut(vehicle, i, false) else SetVehicleDoorOpen(vehicle, i, false, false) end
        end
    end
end

local BLOCK = { 21, 22, 24, 25, 30, 31, 36, 37, 44, 47, 58, 69, 70, 71, 72, 75, 76, 140, 141, 142, 143, 199, 200, 257, 263, 264, 322 }
local LOOK = { 1, 2, 3, 4, 5, 6, 12, 13, 14, 15, 16, 17 }

---@param onDone fun() called when the player goes back to the menu
function Camera.free(onDone)
    if not running or freeMode then return onDone and onDone() end
    freeMode = true
    local sens = cfg.sensitivity or 8.0
    local step = cfg.zoomStep or 0.5
    UI.textUI('[ENTER] Back to menu · Drag: turn · Scroll: zoom · Space: doors · V: inside view', { icon = 'video' })

    while freeMode and running and DoesEntityExist(vehicle) do
        for _, c in ipairs(BLOCK) do DisableControlAction(0, c, true) end
        DisableControlAction(0, 0, true) -- V (next camera), used for the inside view
        if not inside then
            for _, c in ipairs(LOOK) do DisableControlAction(0, c, true) end
            SetMouseCursorActiveThisFrame()
            if IsDisabledControlPressed(0, 24) then
                SetMouseCursorSprite(4) -- grabbing hand
                yaw -= GetDisabledControlNormal(0, 1) * sens
                pitch = lib.math.clamp(pitch + GetDisabledControlNormal(0, 2) * sens, -5.0, 80.0)
            else
                SetMouseCursorSprite(3) -- open hand
            end
            if IsDisabledControlJustPressed(0, 14) then radius = math.min(maxRadius, radius + step) end -- wheel down: out
            if IsDisabledControlJustPressed(0, 15) then radius = math.max(minRadius, radius - step) end -- wheel up: in
        end
        if IsDisabledControlJustPressed(0, 22) then toggleDoors() end
        if IsDisabledControlJustPressed(0, 0) then setInside(not inside) end
        if IsControlJustPressed(0, 191) or IsControlJustPressed(0, 177) or IsDisabledControlJustPressed(0, 200)
            or IsDisabledControlJustPressed(0, 322) then
            freeMode = false
        end
        Wait(0)
    end

    freeMode = false
    setInside(false)
    UI.textUI(false)
    SetMouseCursorSprite(1)
    -- keep ESC from opening the pause menu on the frames right after
    for _ = 1, 10 do DisableControlAction(0, 199, true); DisableControlAction(0, 200, true); Wait(0) end
    if onDone then onDone() end
end

function Camera.stop()
    if not running then return end
    freeMode = false
    running = false
    setInside(false)
    RenderScriptCams(false, true, 600, true, false)
    if cam then DestroyCam(cam, true) end
    cam = nil
end

AddEventHandler('onResourceStop', function(name)
    if name == GetCurrentResourceName() then Camera.stop() end
end)
