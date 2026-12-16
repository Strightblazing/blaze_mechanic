fx_version 'cerulean'
use_experimental_fxv2_oal 'yes'
lua54 'yes'
game 'gta5'

name 'blaze_mechanic'
author 'Blaze Scriptworks'
version '1.0.9'
repository 'Strightblazing/blaze_mechanic'
license 'GPL-3.0-or-later'
description 'Simple mechanic menu for Qbox: customize any vehicle, repair and clean it. ox_lib menus, Lation UI when it runs.'

dependencies {
    'ox_lib',
    'qbx_core',
    'oxmysql',
}

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
    'shared/mods.lua',
    'shared/economy.lua', -- prices from Blaze Economy when it's running
    'bridge/ui.lua',
}

client_scripts {
    'client/data.lua',
    'client/hud.lua',
    'client/camera.lua',
    'client/customize.lua',
    'client/main.lua',
    'client/shops.lua',
    'client/builder.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/logs.lua',
    'server/shops.lua',
    'server/main.lua',
    'server/builder.lua',
    'server/version.lua',
}
