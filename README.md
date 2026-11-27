# Dalington Admin: staff menu

Made by: Dalington Script

Discord:<a href="https://discord.com/users/930243127812431873">
  <img src="https://img.shields.io/badge/DISCORD-Contact%20Developer-5865F2?style=for-the-badge&logo=discord&logoColor=white" alt="Contact Dalington Script on Discord">
</a>

<br><br>

Noclip, spectate, teleport, kick/ban with reasons, vehicle spawning and player management in one NUI menu.
Works on **ESX, QBCore, Qbox and standalone**. No database or other dependency is required.

## Install

1. Drop the `dalington_admin` folder into `resources`.
2. Add `ensure dalington_admin` to `server.cfg`, after your framework.
3. Give yourself a rank (pick ONE of the options below), restart, then press **F10** or type `/admin`.

## Giving yourself access

Permission levels: **1 = moderator, 2 = admin, 3 = superadmin**. A player gets the highest level found in any of these:

**A. `server_config.lua` (easiest)**
```lua
Config.Admins = {
    ['license:0123456789abcdef0123456789abcdef01234567'] = 'superadmin',
    ['discord:123456789012345678'] = 'admin',
}
```
You can find your identifiers by opening the menu once you have access, or in the txAdmin player list.

**B. ACE permissions in `server.cfg`**
```
add_ace group.admin dalington_admin.admin allow
add_principal identifier.license:0123456789abcdef0123456789abcdef01234567 group.admin
```
(`dalington_admin.mod`, `dalington_admin.admin`, `dalington_admin.superadmin`)

**C. Your framework's groups**: ESX `mod/admin/superadmin`, QBCore and Qbox `mod/admin/god`.
This is read automatically, so existing staff keep their access.

Which level each action needs is listed in `Config.Actions` (`server_config.lua`). That file is server-only, so identifiers and
the webhook URL are never sent to players.

## Features

| Area | What it does |
|---|---|
| Players | Live list with search. Spectate, go to, bring, freeze/unfreeze, revive, send message, kick, ban. View health, armor, ping and identifiers. |
| Yourself | Noclip, god mode, invisibility, heal, armor, names above heads, coordinates overlay. |
| Vehicles | Spawn by model or one-click favourites. Repair, clean, flip, max performance, delete current/nearest, delete all empty vehicles within 25 m. |
| Teleport | To waypoint, to coordinates, to presets. "Copy my position" copies a ready-to-paste `vec4(...)`. |
| Bans | Reason, duration (1h / 1d / 1w / 30d / permanent), search, unban. |
| Server | Announcement banner to every player. |

**Noclip controls:** W A S D move, E / Q up and down, Shift fast, Alt slow, mouse wheel changes speed.
**Spectate:** Backspace stops it. The menu also has a stop button.

## Bans

Bans are stored on identifiers **and** hardware tokens, so changing Steam/Discord or reinstalling is not enough to dodge one.
They are checked when a player connects. Expired bans are cleaned up automatically. IP matching is off by default
(`Config.BanIPs`) because shared connections can catch innocent people.
Emergency ban from the server console: `dalban <serverId> <hours, 0 = permanent> <reason>`.

## Safety

* Every action is authorised on the **server**; the menu hiding a button is only cosmetic.
* Admins cannot kick, ban or freeze someone of equal or higher level.
* Every action is printed to the server console and, if you set `Config.Webhook`, posted to Discord.

## Configuring

* `config.lua`: command, key, kick/ban reason buttons, ban durations, favourite vehicles, teleport presets, noclip options, revive events.
* `server_config.lua`: who is staff, what each action needs, webhook, IP matching.

## Revive

Revive always heals and resurrects natively, then also fires `Config.ReviveEvents` so your ambulance script can clear its own state.
Add your script's event name there if it is not already listed.

## Troubleshooting

* **"You do not have permission"**: you have no level yet. See "Giving yourself access", then restart the resource.
* **Spectate says the player is unavailable**: the target must be reachable by OneSync. It works on every modern server (OneSync is default).
* **Vehicle spawns but has no keys/fuel**: set `Config.OnVehicleSpawned` in `config.lua`; common key and fuel scripts are already handled.

## Credits and support

Developed by **Dalington Script**.
Questions, bug reports or custom work: https://discord.com/users/930243127812431873

Please keep the credit in the script files.
