Config = {}

-- UI library: 'auto' (Lation UI when lation_ui is running), true (always Lation), false (always ox_lib)
Config.Lation = 'auto'
Config.NotifyPosition = 'top'
Config.ProgressStyle = 'circle' -- ox_lib only: 'circle' or 'bar'
Config.VersionCheck = true

-- Logs: ox_lib logger, Discord and/or console. Discord needs the webhook in server.cfg (never in this file):
--   set blaze_mechanic_webhook "https://discord.com/api/webhooks/..."
Config.Logs = {
    enabled = true,
    oxLogger = true,
    discord = { enabled = false, convar = 'blaze_mechanic_webhook', name = 'Blaze Mechanic', intervalSeconds = 3 },
    console = false,
    events = { repair = true, clean = true, customize = true, denied = true, builder = true },
}

-- Blaze Mechanic is a service bay for first responders: drive an emergency vehicle up to a bay you built with
-- /mechanicbuilder and wash it, customize it, or repair it. It does not replace Qbox Customs.

-- Admins (this ACE) can use every bay, /mechanicadmin and /mechanicbuilder:
--   add_ace group.admin blaze_mechanic.admin allow
Config.AdminAce = 'blaze_mechanic.admin'

-- The first-responder jobs (job = minimum grade). New bays made in the creator start with these, on duty,
-- emergency vehicles only and free; change any of that per bay in the creator.
Config.FirstResponders = { police = 0, bcso = 0, sasp = 0, ambulance = 0, firefighter = 0 }

-- /mechanic opens the menu anywhere, no bay needed (off by default: first responders use the bays)
Config.Command = {
    enabled = false,
    name = 'mechanic',
    jobs = Config.FirstResponders,
    onDuty = true,        -- the job must be on duty
    free = false,         -- true: nothing costs money from the command
    options = { customize = true, repair = true, clean = true },
}

-- /mechanicbuilder: the in-game creator (admins, the ACE above). Build a bay where you stand, choose what it
-- offers, who can use it and its price, move or delete it. Saved in the database
-- (table blaze_mechanic_shops, made automatically) and live for everyone, no restart.
Config.Builder = {
    enabled = true,
    command = 'mechanicbuilder',
    -- what a new bay starts with (all can be changed per bay)
    newShop = { jobs = Config.FirstResponders, onDuty = true, emergencyOnly = true, free = true },
}

-- Job garage fleet vehicles (Blaze Garages): taking one out opens Customize right away. Only for your own job's
-- fleet vehicles. The changes stay on that vehicle until it's parked or deleted (fleet vehicles aren't owned).
Config.Fleet = {
    enabled = true,
    free = true,          -- false: customizing a fleet vehicle costs like a normal bay
}

-- /mechanicadmin: admins (the ACE above) open everything anywhere, free. Works even when /mechanic is off.
Config.AdminCommand = {
    enabled = true,
    name = 'mechanicadmin',
    free = true,
}

-- What things cost. 0 = free. Paid from the account below ('bank' or 'cash'); if bank is short, cash is tried.
Config.Payment = 'bank'
-- Blaze Economy (optional): when it's running, these fees follow its mech_* prices (shared/economy.lua lists which).
-- The prices below are the fallback. false = always use these.
Config.Economy = true
Config.Prices = {
    repair = 250,
    clean = 50,
    -- customizing: charged once per changed item when you save, by category
    mods = {
        performance = 500,  -- engine, brakes, transmission, suspension, armor, turbo
        cosmetic = 150,     -- body parts, interior, plate, tint, liveries, extras
        paint = 200,        -- colours and pearlescent
        wheels = 200,       -- rims, wheel type, custom tyres, wheel colour, tyre smoke
        lights = 150,       -- xenon, neon
    },
}

-- HUD: hidden while you customize, so it doesn't cover the car. Plug in your own HUD here. HOW (in this order):
--   toggle   = your own function, called with true (show) / false (hide), for example:
--              toggle = function(visible) exports['my_hud']:toggleHud(visible) end,
--              toggle = function(visible) TriggerEvent('my_hud:toggle', visible) end,
--   Blaze Boss Menu running + shareWithBossMenu: its HideHud export
--   resource + export = a HUD export called with true / false, e.g. resource = 'element_hud', export = 'setHudVisible'
--   none of those (or the HUD isn't running): only the minimap is hidden
Config.Hud = {
    enabled = true,
    hideWhileCustomizing = true,
    hideWhileWorking = true,  -- also during a car wash or repair (false = keep the HUD up then)
    hideGameHud = true,       -- also hide the game's own HUD, which hides Luxart Vehicle Control (LVC) and similar HUDs
    -- Siren controller whose siren box hides with the HUD, through its SetHudHidden export. Example: Blaze LVC.
    -- When it's running, the game HUD is left alone; when it isn't, hideGameHud above is used. nil = off.
    lvc = 'blaze_lvc',
    toggle = nil,
    shareWithBossMenu = true,
    resource = 'element_hud',
    export = 'setHudVisible',
}

-- Customize camera: shows the car while the mod menu is open. 'Move camera' in each menu lets you look around
-- (drag to turn, scroll to zoom, Space doors, V inside view, Enter back). enabled = false keeps the normal game camera.
Config.Camera = {
    enabled = true,
    fov = 50.0,
    sensitivity = 8.0, -- how fast dragging turns the camera
    zoomStep = 0.5,    -- metres per scroll click
}

Config.Durations = { repair = 8000, clean = 5000 } -- ms
Config.CarWashSpray = true -- water spray on the car while it's washed

-- Repair also fixes deformation from the VehicleDeformation resource when it's running
Config.UseVehicleDeformation = true

-- Save changes to owned vehicles (player_vehicles.mods through qbx_vehicles) so they stay after the garage
Config.SaveToGarage = true

-- Shops you placed by hand (most servers just use the creator, /mechanicbuilder, and leave this empty).
-- Nothing ships pre-placed, so Blaze Mechanic never sits on top of Qbox Customs. Each one can set:
--   label, coords = vec3(...), radius, blip = { sprite, color, scale } (false = hidden from the map)
--   mode = 'menu' (wash, customize, repair) or 'carwash' (washes right away), options = { customize, repair, clean }
--   jobs = Config.FirstResponders (or { police = 0 }, false = anyone), onDuty, emergencyOnly, free, priceMultiplier
--   interact = 'prop' + prop = { model = 'prop_toolchest_05', coords = vec3(...), heading = 0.0 }: target the prop from inside the vehicle
--   (default: drive in and press E).
--   interact = 'area': no prop, target the bay area itself (from inside the vehicle or on foot)
Config.InteractKey = 38 -- E
-- How far from a bay's centre the drive-in [E] prompt, the prop target and the 'area' target reach (metres). A bay's own radius wins if it's bigger.
-- Big on purpose: fire trucks and ambulances are long, so you don't have to park dead centre.
Config.VehicleRange = 15.0
Config.Locations = {}
