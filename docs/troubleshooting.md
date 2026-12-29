# Troubleshooting

## "Connection refused: getsockopt" in game

The VM answered but nothing is listening on 25565. Either the server is still starting or it is not running.

1. `sudo systemctl status craftoria --no-pager | head -5`
2. If running, wait and use the ready check.
3. If not running, read the newest crash report before starting it.

## Reading crash reports

```
ls -t ~/craftoria/crash-reports | head -3
grep -m1 -A4 "^Description" ~/craftoria/crash-reports/<newest file>
```

| Description | Meaning | Fix |
|---|---|---|
| `Watching Server` | Watchdog killed a frozen tick | `max-tick-time=180000` gives 3 minutes. Check what else was using the CPU. |
| `NullPointerException ... CommandSourceStack.getLevel()` from `advancedperipherals` | A console command arrived while the world was loading | Nothing may type into the console during startup |

## Restart hangs at "deactivating"

Happens when stopping a server that has not finished loading. Press Ctrl+C, then:

```
sudo systemctl kill -s SIGKILL craftoria
sleep 5
sudo systemctl start craftoria
```

Safe while the server is still loading.

## "Failed to log in ... Service unavailable"

Mojang's login service, not this server. Wait a few minutes and retry once. Space out retries. Never set `online-mode=false`.

## "Channel ... missing on the server side"

A client mod also needs to be on the server. Disable it on the client, or copy its jar to `~/craftoria/mods` and restart.

## "Mod X requires Y" when launching the client

A dependency did not install or is the wrong version. Known cases:

- ComputerCraft missing after a profile import: copy `cc-tweaked-1.21.1-forge-1.120.2.jar` into the profile's `mods` folder.
- XaeroPlus and Studious Keybinds need newer versions than 1.37.0 ships. Keep them disabled.

## Memory kill check

```
free -m
sudo dmesg -T | grep -i -E "killed process|out of memory" | tail -5
```

No output on the second command means Linux did not kill the server for memory.

## Nightly restarts

Symptom: the server stops around 1:30 to 2:00 AM Eastern. Cause was Ubuntu's daily update restarting services. Confirm the fix is in place:

```
systemctl list-timers apt-daily* --no-pager
cat /etc/needrestart/conf.d/craftoria.conf
```

Timers should show 09:30 and 10:00 UTC. The conf file should contain the `craftoria` line. Source files are in `server/system/`.
