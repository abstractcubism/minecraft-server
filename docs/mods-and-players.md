# Mods and players

## Extra mods on top of official 1.37.0

Server and every client:

- `fairylights-neoforge-1.21.1-1.3.1.jar`
- `integratedcrafting-1.21.1-neoforge-1.8.1.jar`
- `integratedterminals-1.21.1-neoforge-1.11.2.jar`
- `inventorysorter-1.21.1-24.0.24.jar`
- `trashslot-neoforge-1.21.1-21.1.11.jar`
- `Twigs-1.21.1-3.1.2.jar`
- `xaeros_waystones_compatibility-NeoForge-1.21.1-2.1.0.jar`

Server only (harmless on clients):

- `Chunky-NeoForge-1.4.23.jar`

Client only, in the your edited Craftoria profile profile: Ambient Environment, Rustling Leaves, Visuality, xmmp.

Disabled, incompatible with 1.37.0: XaeroPlus, Studious Keybinds.

## Adding a mod

1. Install it in the client profile and confirm the game loads.
2. Copy the jar to `~/craftoria/mods` with `scp`.
3. `sudo systemctl restart craftoria`, then the ready check.
4. Everyone adds the same jar to their profile.

Worldgen mods only affect new chunks. The world was pregenerated with Chunky to radius 3000 in the overworld and 1000 in the Nether, so new worldgen content will not appear there.

## Onboarding a player

1. Export your edited Craftoria profile from CurseForge: three dots next to Play, Export profile. Keep XaeroPlus and Studious Keybinds disabled first.
2. They import the zip in CurseForge.
3. They copy `cc-tweaked-1.21.1-forge-1.120.2.jar` into the profile's `mods` folder. The import skips it.
4. They set RAM to 8192 MB in the profile settings.
5. In the server console: `whitelist add <name>`.
6. They join `<SERVER_IP>`.
