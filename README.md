# Blaze Mechanic

A small service bay for **first responders** on Qbox, by Blaze Scriptworks. Free and open source (GPL-3.0).

Police, EMS and fire drive an emergency vehicle up to a bay, press **E**, and can **wash** it, **customize** it and **repair** it. That's all it does: it's its own resource and does not replace Qbox Customs (no shops are pre-placed; you build the bays in game with **/mechanicbuilder**). Admins can also open it anywhere with **/mechanicadmin**.

What a bay offers:

- **Customize**: modify any vehicle. Every change shows on the car right away, and you keep it (and pay) or discard it when you're done.
  - **Camera**: the camera shows the car while you customize. Pick **Move camera** at the top of any menu to look around: drag to turn, scroll to zoom, Space opens the doors, V for the inside view, Enter (or Backspace/ESC) goes back to the menu. The camera stays where you left it.
  - **Performance**: engine, brakes, transmission, suspension, armor, turbo
  - **Body Parts**: every body and interior slot the vehicle has (spoilers, bumpers, hood, roof, seats, steering wheel, horn and more)
  - **Paint**: primary, secondary, pearlescent, wheel, interior and dashboard colour. Classic, matte, metal and chrome colours, plus any custom hex colour
  - **Wheels**: wheel type, rims (front and rear on bikes), custom tyres, wheel colour, tyre smoke
  - **Lights**: xenon headlights and colour, neon per side and colour
  - **Liveries**: mod liveries, base liveries and roof liveries
  - **Extras**: turn each vehicle extra on or off
  - **Windows & Plate**: window tint, plate style
  - **Doors**: open the doors, hood and trunk to have a look
- **Repair Vehicle**: engine, body, tank, tyres and dents (also clears VehicleDeformation's saved dents)
- **Car Wash**: removes dirt and decals, with a water spray on the car

**Car washes** are their own kind of shop: drive in, press **E** and it washes right away, no menu.

Each shop uses **one** of three ways: **drive in + E** (a text prompt while you drive in), **target a prop** (tool chest, workbench, bucket...: target it from inside the vehicle, it works on the vehicle you're driving), or **target the area** (no prop: target the bay itself with ox_target, from inside the vehicle or on foot). Without ox_target the prop and area shops fall back to **E**. Turn off **Show on the map** to keep a shop hidden.

Any shop can be locked to **emergency vehicles only** (police, EMS and fire vehicles).

Changes to owned vehicles are saved to the garage (`player_vehicles.mods`, through qbx_vehicles).

- **Job garage fleet** (Blaze Garages): take a fleet vehicle out of a job garage and Customize opens on its own a moment later (your own job's fleet vehicles only, free by default: `Config.Fleet`).

## Building bays

**/mechanicbuilder** (admins) builds and edits bays in game. A new bay starts as: first-responder jobs (`Config.FirstResponders`), on duty, emergency vehicles only, free. Change any of that per bay. To charge them, untick **Free** and set the bay's car wash, repair and customize fees (leave a fee empty to use `Config.Prices`). Money comes from their bank, or cash if the bank is short (`Config.Payment`). Changes are saved in the database (the `blaze_mechanic_shops` table is made automatically) and show up for everyone right away, no restart.

- **New service bay here** / **New car wash here**: made where you stand
- **Edit details**: name, type (mechanic shop or car wash), how you use it (drive in + E, target a prop, or target the area) and which prop, what the menu offers (Customize, Repair, Car Wash), radius, which jobs can use it (empty = anyone) and on duty only, emergency vehicles only, **Free** or this bay's own fees (car wash fee, repair fee, customize fee per change), map icon and colour
- **Move (3D preview)**, **Move here**, **Place prop (3D preview)**, **Teleport there**, **Delete**
- **3D preview**: a see-through ghost of the prop (or a ghost circle showing how far the bay reaches) follows where you aim. **Scroll** rotates (hold **Shift** for bigger steps), **left click or Enter** places it, **right click or Backspace** cancels. Picking a new prop in Edit details opens the preview too.
- **Show areas**: draws each shop's area on the ground so you can see where E works
- **Restore default shops**: puts the shops from `config.lua` back the way the config has them

Shops can also be written in `config.lua` (`Config.Locations`, empty by default); the creator can edit or delete those too.

## Requirements

- [ox_lib](https://github.com/communityox/ox_lib)
- [oxmysql](https://github.com/communityox/oxmysql) (saves the shops from the creator)
- [qbx_core](https://github.com/Qbox-project/qbx_core) (qbx_vehicles to save mods to owned vehicles)
- Optional: [ox_target](https://github.com/communityox/ox_target) for prop shops (without it you press E next to the prop)
- Optional: [Lation UI](https://lationscripts.com) (`lation_ui`). While it runs, every menu, dialog, notification and progress bar uses it. Otherwise ox_lib.

## Install

1. Put `blaze_mechanic` in your resources and add `ensure blaze_mechanic` after ox_lib, oxmysql and qbx_core.
2. Check `Config.FirstResponders` in `config.lua` matches your police, EMS and fire job names (default: police, bcso, sasp, ambulance, firefighter).
3. Give admins access in `server.cfg`: `add_ace group.admin blaze_mechanic.admin allow`.
4. In game, go where the bay should be and run `/mechanicbuilder` → **New service bay here**. Done: on-duty first responders can drive up in an emergency vehicle and press **E**.

## Config

| Setting | What it does |
| --- | --- |
| `Config.Lation` | `'auto'` (Lation when it runs), `true`, or `false` (always ox_lib) |
| `Config.FirstResponders` | The police, EMS and fire jobs; new bays start with these |
| `Config.Command` | `/mechanic` (off by default: opens anywhere without a bay) on or off, its name, which jobs (`false` = anyone), on-duty only, free or paid, which options |
| `Config.AdminCommand` | `/mechanicadmin`: admins open every option anywhere, free (even when /mechanic is off) |
| `Config.Builder` | `/mechanicbuilder` on or off, its command name, and what a new bay starts with (`newShop`) |
| `Config.VehicleRange` | How far the drive-in [E] prompt, the prop target and the area target reach (default 15 m, so long trucks don't have to park dead centre). A bay's own radius wins if it's bigger |
| `Config.Locations` | Shops written by hand (empty by default): label, coords, mode (`'menu'` or `'carwash'`), interact (`'zone'`, `'prop'` or `'area'`) and prop, emergencyOnly, radius, jobs, onDuty, free, priceMultiplier, options, blip |
| `Config.CarWashSpray` | Water spray on the car while it's washed |
| `Config.Prices` | Fees when a bay has no fees of its own: repair, car wash (`clean`), and customizing per changed item by category. Each bay can be **Free** or set its own fees in the creator |
| `Config.Economy` | With [Blaze Economy](https://github.com/Strightblazing/blaze_economy) running, `Config.Prices` follows its prices (repair `mech_basic_repair`, wash `mech_wash`, performance `mech_brakes_level`, cosmetic `mech_cosmetic`, paint `mech_respray`, wheels `mech_wheels`, lights `mech_lights`) and updates when new prices are applied. The config prices are the fallback; a bay's own fees and free bays still win. `false` = always use `Config.Prices` |
| `Config.Payment` | `'bank'` or `'cash'` first (the other account is tried when short) |
| `Config.SaveToGarage` | Save changes to owned vehicles |
| `Config.Camera` | Customize camera on or off, field of view, drag speed, zoom step |
| `Config.Hud` | Hide the HUD while customizing (and optionally during a wash or repair). Plug in your HUD's show/hide: your own `toggle` function, or `resource` + `export` |
| `Config.Logs` | Logs to ox_lib's logger, Discord and/or the console; turn each event (repair, clean, customize, denied, builder) on or off |

Every check (jobs, distance, price) happens again on the server, so the client can't skip paying.

## HUD

The HUD hides while you customize so it doesn't cover the car, and comes back when you're done. Point `Config.Hud` at your HUD:

```lua
Config.Hud = {
    enabled = true,
    hideWhileCustomizing = true,
    hideWhileWorking = true,  -- also during a car wash or repair (false = keep the HUD up then)
    hideGameHud = true,       -- also hide the game's own HUD, which hides Luxart Vehicle Control (LVC) and similar HUDs
    lvc = 'blaze_lvc',        -- siren controller with a SetHudHidden export (e.g. Blaze LVC): its siren box hides too
    -- your own function (true = show, false = hide):
    toggle = function(visible) exports['my_hud']:toggleHud(visible) end,
    -- or a HUD export that takes true / false:
    resource = 'element_hud', export = 'setHudVisible',
}
```

With neither set (or the HUD not running), only the minimap is hidden.

## Logs

Every repair, car wash, saved customization (plate, price, what changed, saved to garage or not) every player turned away and every change made in the shop creator is logged. Discord logs are off by default. To turn them on, set `Config.Logs.discord.enabled = true` and put the webhook in `server.cfg` (never in the config, so it stays out of the repo):

```
set blaze_mechanic_webhook "https://discord.com/api/webhooks/..."
```

Each Discord post is titled `Blaze Mechanic · <Event>`.

## Export

```lua
exports.blaze_mechanic:Open('command') -- or a shop key: 'd1' is the first shop in Config.Locations
exports.blaze_mechanic:Customize('fleet') -- straight into Customize for the vehicle you drive ('fleet', 'command', 'admin' or a shop key)
```

## Support

Blaze Scriptworks Discord: https://discord.gg/u6b6nCDJMa
