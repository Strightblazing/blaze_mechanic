-- Names for the menus: mod slots, colours, wheel types, lights. Edit labels freely.
Data = {}

-- Performance upgrades (levels from the vehicle)
Data.performance = {
    { type = 11, label = 'Engine', icon = 'gears' },
    { type = 12, label = 'Brakes', icon = 'circle-stop' },
    { type = 13, label = 'Transmission', icon = 'gear' },
    { type = 15, label = 'Suspension', icon = 'arrows-up-down' },
    { type = 16, label = 'Armor', icon = 'shield-halved' },
}

-- Body and interior parts (only the ones the vehicle has are shown)
Data.body = {
    { type = 0, label = 'Spoiler' }, { type = 1, label = 'Front Bumper' }, { type = 2, label = 'Rear Bumper' },
    { type = 3, label = 'Side Skirts' }, { type = 4, label = 'Exhaust' }, { type = 5, label = 'Roll Cage' },
    { type = 6, label = 'Grille' }, { type = 7, label = 'Hood' }, { type = 8, label = 'Left Fender' },
    { type = 9, label = 'Right Fender' }, { type = 10, label = 'Roof' }, { type = 14, label = 'Horn' },
    { type = 25, label = 'Plate Holder' }, { type = 26, label = 'Vanity Plate' }, { type = 27, label = 'Trim' },
    { type = 28, label = 'Ornaments' }, { type = 29, label = 'Dashboard' }, { type = 30, label = 'Dials' },
    { type = 31, label = 'Door Speakers' }, { type = 32, label = 'Seats' }, { type = 33, label = 'Steering Wheel' },
    { type = 34, label = 'Shifter' }, { type = 35, label = 'Plaques' }, { type = 36, label = 'Speakers' },
    { type = 37, label = 'Trunk' }, { type = 38, label = 'Hydraulics' }, { type = 39, label = 'Engine Block' },
    { type = 40, label = 'Air Filter' }, { type = 41, label = 'Struts' }, { type = 42, label = 'Arch Covers' },
    { type = 43, label = 'Aerials' }, { type = 44, label = 'Trim B' }, { type = 45, label = 'Fuel Tank' },
    { type = 46, label = 'Windows' },
}

Data.colors = {
    { group = 'Classic', list = {
        { 0, 'Black' }, { 1, 'Graphite' }, { 2, 'Black Steel' }, { 3, 'Dark Silver' }, { 4, 'Silver' },
        { 5, 'Blue Silver' }, { 6, 'Steel Gray' }, { 7, 'Shadow Silver' }, { 8, 'Stone Silver' },
        { 9, 'Midnight Silver' }, { 10, 'Gun Metal' }, { 11, 'Anthracite Gray' }, { 27, 'Red' },
        { 28, 'Torino Red' }, { 29, 'Formula Red' }, { 30, 'Blaze Red' }, { 31, 'Graceful Red' },
        { 32, 'Garnet Red' }, { 33, 'Desert Red' }, { 34, 'Cabernet Red' }, { 35, 'Candy Red' },
        { 36, 'Sunrise Orange' }, { 37, 'Classic Gold' }, { 38, 'Orange' }, { 49, 'Dark Green' },
        { 50, 'Racing Green' }, { 51, 'Sea Green' }, { 52, 'Olive Green' }, { 53, 'Green' },
        { 54, 'Gasoline Blue Green' }, { 61, 'Midnight Blue' }, { 62, 'Dark Blue' }, { 63, 'Saxony Blue' },
        { 64, 'Blue' }, { 65, 'Mariner Blue' }, { 66, 'Harbor Blue' }, { 67, 'Diamond Blue' }, { 68, 'Surf Blue' },
        { 69, 'Nautical Blue' }, { 70, 'Bright Blue' }, { 71, 'Purple Blue' }, { 72, 'Spinnaker Blue' },
        { 73, 'Ultra Blue' }, { 88, 'Yellow' }, { 89, 'Race Yellow' }, { 90, 'Bronze' }, { 91, 'Dew Yellow' },
        { 92, 'Lime Green' }, { 94, 'Feltzer Brown' }, { 95, 'Creek Brown' }, { 96, 'Chocolate Brown' },
        { 97, 'Maple Brown' }, { 98, 'Saddle Brown' }, { 99, 'Straw Brown' }, { 100, 'Moss Brown' },
        { 101, 'Bison Brown' }, { 102, 'Woodbeech Brown' }, { 104, 'Sienna Brown' }, { 105, 'Sandy Brown' },
        { 106, 'Bleached Brown' }, { 107, 'Cream' }, { 111, 'Ice White' }, { 112, 'Frost White' },
        { 135, 'Hot Pink' }, { 136, 'Salmon Pink' }, { 137, 'Pfister Pink' }, { 138, 'Bright Orange' },
        { 142, 'Midnight Purple' }, { 143, 'Wine Red' }, { 145, 'Bright Purple' },
    } },
    { group = 'Matte', list = {
        { 12, 'Matte Black' }, { 13, 'Matte Gray' }, { 14, 'Matte Light Gray' }, { 131, 'Matte White' },
        { 39, 'Matte Red' }, { 40, 'Matte Dark Red' }, { 41, 'Matte Orange' }, { 42, 'Matte Yellow' },
        { 55, 'Matte Lime Green' }, { 128, 'Matte Green' }, { 151, 'Matte Forest Green' },
        { 152, 'Matte Olive Drab' }, { 155, 'Matte Foliage Green' }, { 82, 'Matte Dark Blue' },
        { 83, 'Matte Blue' }, { 84, 'Matte Midnight Blue' }, { 148, 'Matte Purple' }, { 149, 'Matte Dark Purple' },
        { 153, 'Matte Desert Brown' }, { 154, 'Matte Desert Tan' },
    } },
    { group = 'Metals', list = {
        { 117, 'Brushed Steel' }, { 118, 'Brushed Black Steel' }, { 119, 'Brushed Aluminium' },
        { 158, 'Pure Gold' }, { 159, 'Brushed Gold' }, { 120, 'Chrome' },
    } },
}

Data.wheelTypes = {
    { 0, 'Sport' }, { 1, 'Muscle' }, { 2, 'Lowrider' }, { 3, 'SUV' }, { 4, 'Offroad' }, { 5, 'Tuner' },
    { 6, 'Bike' }, { 7, 'High End' }, { 8, "Benny's Original" }, { 9, "Benny's Bespoke" }, { 10, 'Open Wheel' },
    { 11, 'Street' }, { 12, 'Track' },
}

Data.xenon = {
    { -1, 'Stock' }, { 0, 'White' }, { 1, 'Blue' }, { 2, 'Electric Blue' }, { 3, 'Mint Green' }, { 4, 'Lime Green' },
    { 5, 'Yellow' }, { 6, 'Golden Shower' }, { 7, 'Orange' }, { 8, 'Red' }, { 9, 'Pony Pink' }, { 10, 'Hot Pink' },
    { 11, 'Purple' }, { 12, 'Blacklight' },
}

-- Neon and tyre smoke presets (RGB)
Data.lightColors = {
    { 'White', 222, 222, 255 }, { 'Blue', 2, 21, 255 }, { 'Electric Blue', 3, 83, 255 }, { 'Mint Green', 0, 255, 140 },
    { 'Lime Green', 94, 255, 1 }, { 'Yellow', 255, 255, 0 }, { 'Golden Shower', 255, 150, 0 },
    { 'Orange', 255, 62, 0 }, { 'Red', 255, 1, 1 }, { 'Pony Pink', 255, 50, 100 }, { 'Hot Pink', 255, 5, 190 },
    { 'Purple', 35, 1, 255 }, { 'Blacklight', 15, 3, 255 },
}

Data.neonSides = { { 0, 'Left' }, { 1, 'Right' }, { 2, 'Front' }, { 3, 'Back' } }

Data.tints = {
    { 0, 'None' }, { 4, 'Stock' }, { 3, 'Light Smoke' }, { 2, 'Dark Smoke' }, { 1, 'Pure Black' }, { 5, 'Limo' },
    { 6, 'Green' },
}

Data.plates = {
    { 0, 'Blue on White 1' }, { 3, 'Blue on White 2' }, { 4, 'Blue on White 3' }, { 1, 'Yellow on Black' },
    { 2, 'Yellow on Blue' }, { 5, 'North Yankton' },
}

Data.doors = { { 0, 'Front Left Door' }, { 1, 'Front Right Door' }, { 2, 'Rear Left Door' }, { 3, 'Rear Right Door' },
    { 4, 'Hood' }, { 5, 'Trunk' } }
