fx_version 'cerulean'
game 'gta5'

name 'pvp-lung-capacity'
author 'openlewa'
description 'Underwater lung volume HUD that unlocks more breath by diving'
version '1.0.0'
lua54 'yes'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

client_script 'client.lua'
server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua'
}

dependencies {
    'ox_lib',
    'oxmysql',
    'nd-pvp-bridge',
}
