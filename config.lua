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

-- Who may use the menu. jobs = { jobName = minGrade } (false = anyone). Players with the ACE below always can.
--   add_ace group.admin blaze_mechanic.admin allow
Config.AdminAce = 'blaze_mechanic.admin'

-- /mechanic opens the menu anywhere (for the jobs listed, or anyone when jobs = false)
Config.Command = {
    enabled = true,
    name = 'mechanic',
    jobs = { mechanic = 0 },
    onDuty = true,        -- the job must be on duty
    free = false,         -- true: nothing costs money from the command
    options = { customize = true, repair = true, clean = true },
}

-- /mechanicbuilder: the in-game shop creator (admins, the ACE above). Make mechanic shops and car washes where
-- you stand, choose what each offers, who can use it and its price, move or delete them. Saved in the database
-- (table blaze_mechanic_shops, made automatically) and live for everyone, no restart.
Config.Builder = {
    enabled = true,
    command = 'mechanicbuilder',
}

-- /mechanicadmin: admins (the ACE above) open everything anywhere, free. Works even when /mechanic is off.
Config.AdminCommand = {
    enabled = true,
    name = 'mechanicadmin',
    free = true,
}

-- What things cost. 0 = free. Paid from the account below ('bank' or 'cash'); if bank is short, cash is tried.
Config.Payment = 'bank'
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

-- Default shops (the creator, /mechanicbuilder, can edit or delete these and add more). Drive in, press E.
-- Each one can set: mode ('menu' = mechanic shop, 'carwash' = washes right away), jobs (false = anyone, or { mechanic = 0 }), onDuty, free, priceMultiplier, options, blip (false = none)
--   interact = 'prop' + prop = { model = 'prop_toolchest_05', coords = vec3(...), heading = 0.0 }: target the prop on foot,
--   it works on the nearest car parked within radius of coords (default: drive in and press E)
--   emergencyOnly = true: only emergency-class vehicles (police, EMS, fire)
Config.InteractKey = 38 -- E
Config.Locations = {
    {
        label = 'Los Santos Customs',
        coords = vec3(-337.39, -136.92, 39.01),
        radius = 6.0,
        jobs = false,
        priceMultiplier = 1.0,
        options = { customize = true, repair = true, clean = true },
        blip = { sprite = 72, color = 47, scale = 0.7 },
    },
    {
        label = 'Los Santos Customs Airport',
        coords = vec3(-1155.04, -2007.18, 13.18),
        radius = 6.0,
        jobs = false,
        options = { customize = true, repair = true, clean = true },
        blip = { sprite = 72, color = 47, scale = 0.7 },
    },
    {
        label = 'Los Santos Customs La Mesa',
        coords = vec3(731.81, -1088.82, 22.17),
        radius = 6.0,
        jobs = false,
        options = { customize = true, repair = true, clean = true },
        blip = { sprite = 72, color = 47, scale = 0.7 },
    },
    {
        label = "Benny's Original Motorworks",
        coords = vec3(-211.55, -1324.55, 30.89),
        radius = 6.0,
        jobs = { mechanic = 0 }, -- mechanics only, no charge
        onDuty = true,
        free = true,
        options = { customize = true, repair = true, clean = true },
        blip = { sprite = 446, color = 5, scale = 0.7 },
    },
    {
        label = 'Sandy Shores Repair',
        coords = vec3(1175.0, 2640.0, 37.75),
        radius = 6.0,
        jobs = false,
        options = { customize = false, repair = true, clean = true },
        blip = { sprite = 402, color = 47, scale = 0.6 },
    },
    {
        label = 'Paleto Bay Repair',
        coords = vec3(110.8, 6626.46, 31.79),
        radius = 6.0,
        jobs = false,
        options = { customize = false, repair = true, clean = true },
        blip = { sprite = 402, color = 47, scale = 0.6 },
    },
}
