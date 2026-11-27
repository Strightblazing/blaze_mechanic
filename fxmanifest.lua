fx_version 'cerulean'
use_experimental_fxv2_oal 'yes'
lua54 'yes'
game 'gta5'

name 'blaze_mechanic'
author 'Blaze Scriptworks'
version '1.0.0'
repository 'Strightblazing/blaze_mechanic'
license 'GPL-3.0-or-later'
description 'Simple mechanic menu for Qbox: customize any vehicle, repair and clean it. ox_lib menus, Lation UI when it runs.'

dependencies {
    'ox_lib',
    'qbx_core',
}

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
    'shared/mods.lua',
    'bridge/ui.lua',
}

client_scripts {
    'client/data.lua',
    'client/camera.lua',
    'client/customize.lua',
    'client/main.lua',
}

server_scripts {
    'server/logs.lua',
    'server/main.lua',
    'server/version.lua',
}
