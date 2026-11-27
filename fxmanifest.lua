--[[
    Dalington Script
    Discord: https://discord.com/users/930243127812431873
    Please keep this credit in place.
]]

fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'dalington_admin'
author 'Dalington Script'
description 'Admin menu: noclip, spectate, teleport, kick/ban with reasons, vehicle spawning and player management. Works on ESX, QBCore, Qbox and standalone.'
version '1.0.0'

shared_script 'config.lua'

server_scripts {
    'server_config.lua',
    'bridge/server.lua',
    'server/main.lua',
}

client_scripts {
    'bridge/client.lua',
    'client/main.lua',
}

ui_page 'web/index.html'

files {
    'web/index.html',
    'web/style.css',
    'web/app.js',
}
