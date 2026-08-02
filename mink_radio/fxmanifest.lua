fx_version 'cerulean'
games { 'gta5' }

author 'mink'
description 'Open-source car radio'
version '1.0.0'

lua54 'yes'

shared_scripts {
    'config.lua',
    'shared.lua',
    'locales/*.lua',
}

client_scripts {
    'client/commands.lua',
    'sound/main.lua',
    'sound/debug.lua',
    'sound/commands.lua',
    'sound/events.lua',
    'sound/effects/main.lua',
    'sound/exports/info.lua',
    'sound/exports/events.lua',
    'sound/exports/main.lua',
    'sound/exports/play.lua',
    'sound/exports/manipulation.lua',
    'client/main.lua',
    'client/nui.lua',
    'client/sync.lua',
}

server_scripts {
    'server/main.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/index2.html',
    'html/scripts/*.js',
    'html/scripts/libs/*.js',
    'html/css/*.css',
    'html/css/second/*.css',
    'html/css/img/*.png',
}
