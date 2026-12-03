# Blaze Mechanic

A simple mechanic menu for Qbox by Blaze Scriptworks. Free and open source (GPL-3.0).

Open it at a mechanic shop (drive in, press **E**) or with **/mechanic** (admins: **/mechanicadmin**, anywhere, free):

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

A shop can also use a **prop** instead of the drive-in E: park in the shop area, get out and target the prop (tool chest, workbench, bucket...). It works on the nearest car parked in the area; Customize puts you in the driver seat. With ox_target off, press **E** next to the prop. Turn off **Show on the map** to keep a shop hidden.

Any shop can be locked to **emergency vehicles only** (police, EMS and fire vehicles).

Changes to owned vehicles are saved to the garage (`player_vehicles.mods`, through qbx_vehicles).

## Shop creator

**/mechanicbuilder** (admins) makes and edits shops in game. Changes are saved in the database (the `blaze_mechanic_shops` table is made automatically) and show up for everyone right away, no restart.

- **New mechanic shop here** / **New car wash here**: made where you stand
- **Edit details**: name, type (mechanic shop or car wash), how you use it (drive in + E, or target a prop on foot) and which prop, what the menu offers (Customize, Repair, Car Wash), radius, which jobs can use it (empty = anyone) and on duty only, emergency vehicles only, free or a price multiplier, map icon and colour
- **Move here** (for prop shops: the parking area), **Place prop here**, **Teleport there**, **Delete**
- **Show areas**: draws each shop's area on the ground so you can see where E works
- **Restore default shops**: puts the shops from `config.lua` back the way the config has them

The shops in `config.lua` (`Config.Locations`) are the defaults; the creator can edit or delete them too.

## Requirements

- [ox_lib](https://github.com/communityox/ox_lib)
- [oxmysql](https://github.com/communityox/oxmysql) (saves the shops from the creator)
- [qbx_core](https://github.com/Qbox-project/qbx_core) (qbx_vehicles to save mods to owned vehicles)
- Optional: [ox_target](https://github.com/communityox/ox_target) for prop shops (without it you press E next to the prop)
- Optional: [Lation UI](https://lationscripts.com) (`lation_ui`). While it runs, every menu, dialog, notification and progress bar uses it. Otherwise ox_lib.

## Install

1. Put `blaze_mechanic` in your resources and add `ensure blaze_mechanic` after ox_lib, oxmysql and qbx_core.
2. Edit `config.lua`: prices, the commands and the default shops. Make more shops in game with `/mechanicbuilder`.
3. Give admins access: `add_ace group.admin blaze_mechanic.admin allow`. They can use /mechanic and every location, `/mechanicadmin` opens everything anywhere for free, and `/mechanicbuilder` opens the shop creator.

## Config

| Setting | What it does |
| --- | --- |
| `Config.Lation` | `'auto'` (Lation when it runs), `true`, or `false` (always ox_lib) |
| `Config.Command` | `/mechanic` on or off, its name, which jobs (`false` = anyone), on-duty only, free or paid, which options |
| `Config.AdminCommand` | `/mechanicadmin`: admins open every option anywhere, free (even when /mechanic is off) |
| `Config.Builder` | `/mechanicbuilder` shop creator on or off, and its command name |
| `Config.Locations` | Default shops: label, coords, mode (`'menu'` or `'carwash'`), interact (`'zone'` or `'prop'`) and prop, emergencyOnly, radius, jobs, onDuty, free, priceMultiplier, options, blip |
| `Config.CarWashSpray` | Water spray on the car while it's washed |
| `Config.Prices` | Repair, clean, and customizing per changed item by category (0 = free) |
| `Config.Payment` | `'bank'` or `'cash'` first (the other account is tried when short) |
| `Config.SaveToGarage` | Save changes to owned vehicles |
| `Config.Camera` | Customize camera on or off, field of view, drag speed, zoom step |
| `Config.Logs` | Logs to ox_lib's logger, Discord and/or the console; turn each event (repair, clean, customize, denied, builder) on or off |

Every check (jobs, distance, price) happens again on the server, so the client can't skip paying.

## Logs

Every repair, car wash, saved customization (plate, price, what changed, saved to garage or not) every player turned away and every change made in the shop creator is logged. Discord logs are off by default. To turn them on, set `Config.Logs.discord.enabled = true` and put the webhook in `server.cfg` (never in the config, so it stays out of the repo):

```
set blaze_mechanic_webhook "https://discord.com/api/webhooks/..."
```

Each Discord post is titled `Blaze Mechanic · <Event>`.

## Export

```lua
exports.blaze_mechanic:Open('command') -- or a shop key: 'd1' is the first shop in Config.Locations
```

## Support

Blaze Scriptworks Discord: https://discord.gg/u6b6nCDJMa
