# Incidents

Every outage so far, written as short postmortems. Each one changed how the server is run.

## 1. The server vanished overnight (Nov 20)

**Symptom.** "Connection refused" the next day. The VM was up.

**Evidence.**
- `uptime`: up 2 days, so no reboot.
- `pgrep -af java`: nothing running.
- `tmux ls`: no session at all.
- Log ended at 1:06 AM with "Log writer closed" and no "Stopping server" line, and no crash report.

**Root cause.** A clean shutdown signal with no `stop` command and no crash points to the process being tied to an SSH session that closed. The server had been restarted in a plain SSH window instead of inside tmux, and when that window closed, it took the server with it.

**Fix.** Moved the server to a **systemd service** that starts it inside tmux. It no longer belongs to any SSH session, starts on boot, and restarts after crashes. ServerStarter's own `autoRestart` was turned off so the two restart systems would not fight.

## 2. Crash during the first systemd start (Nov 22)

**Symptom.** The server died about 4.5 minutes into startup.

**Evidence.** Crash report: `NullPointerException: Cannot invoke ServerLevel.dimension() because CommandSourceStack.getLevel() is null`, thrown from **Advanced Peripherals** while handling a **console command**.

**Root cause.** The only thing typing into the console automatically was the load-alert script. CPU is pinned during startup, so the script fired its `say`. Advanced Peripherals hooks every command and assumes a world exists. During startup it does not, so it crashes. A mod bug, triggered by our script.

**Fix.** Added a guard to the script: exit unless `Server Started!` is in `latest.log`. This turned out to be wrong. See incident 4.

## 3. Nightly restarts (Nov 25 to 28)

**Symptom.** After 13 hours of play, the server dropped at about 1:50 AM. Earlier crash reports from Nov 25 and 26 were all between 1:30 and 2:00 AM too.

**Evidence.** The journal around the drop:

```
06:50:31  systemd: Starting apt-daily-upgrade.service
06:50:50  systemd: craftoria.service: Deactivated successfully.
```

The two earlier crash reports both said `Watching Server`: Minecraft's watchdog killing a tick that ran past 60 seconds.

**Root cause.** Ubuntu's daily unattended upgrade. After installing updated libraries, `needrestart` restarts every service still using the old ones, which included the server. On nights it did not restart the service outright, the upgrade competed with the server for two cores long enough for the watchdog to kill it.

**Fix.**
- `needrestart` told to skip `craftoria.service`.
- `apt-daily` and `apt-daily-upgrade` moved to 09:30 and 10:00 UTC (4:30 and 5:00 AM Eastern), outside play hours.
- `max-tick-time` raised from 60,000 to **180,000** ms, so a temporary stall does not kill the server but a real hang still does.

No memory kill was involved: `dmesg` showed nothing, and the service had peaked at 10.5 GB of the 12 GB VM.

## 4. Recovery made it worse (Nov 28)

Bringing the server back after incident 3 hit three more problems in a row.

**4a. Watchdog during startup.** The first restart was killed by the watchdog at the old 60-second limit. The `max-tick-time` change had not been applied yet. Applied it.

**4b. Restart hung at "deactivating".** `systemctl restart` runs the stop step first, which types `stop` into the console and waits for tmux to exit. A server that is still loading cannot process `stop`, so systemd waited out its full 3-minute timeout, then sat in `final-sigterm`. Fix in the moment: `systemctl kill -s SIGKILL`, then `start`. Lesson: never restart a server that is still loading.

**4c. The incident 2 crash, again.** Same Advanced Peripherals NPE, same trigger. The guard from incident 2 checked for the text `Server Started!`. That text also appears **early in the startup log, in the mod list**, because Craftoria includes a mod literally named "Server Started":

```
Server Started! 1.0 (serverstarted)
```

So the guard passed during startup, and the script fired anyway. The same false positive also made "is it up yet?" checks lie.

**Fix.** Removed the script from crontab. The correct ready line is specific to the mod's logger:

```
grep "ServerStarted/]: Server Started" ~/craftoria/logs/latest.log
```

The repo's `server/mc-monitor.sh` uses that check, but stays disabled. In-game alerts are a nice extra. They should not be able to take the server down, and `/spark health` covers the same need on demand.

## Patterns

- **Read the evidence before guessing.** `uptime`, `pgrep`, the journal timeline and the crash report's `Description` line settled each of these. Two of the four first guesses were wrong.
- **Anything that writes into the console is a risk during startup.** Several Craftoria mods assume a loaded world.
- **Same time every night means a scheduled job.** Line the crash timestamps up against the journal.
- **Two cores have no slack.** Anything else on the VM, even package updates, competes directly with the game loop.
