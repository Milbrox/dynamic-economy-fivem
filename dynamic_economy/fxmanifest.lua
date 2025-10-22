fx_version 'cerulean'
game 'gta5'

author 'Vent'
description 'Dynamic Economy-System'

shared_script 'config.lua'
shared_script '@es_extended/imports.lua'

client_script 'client.lua'
server_script '@oxmysql/lib/MySQL.lua'
server_script 'server.lua'

ui_page 'html/ui.html'

files {
    'html/ui.html'
}