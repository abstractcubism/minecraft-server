# Setup commands

Every command used to build this server, in the order it was run. The [build log](build-log.md) explains why. This file is the how.

Conventions:

- **PC (PowerShell)** and **PC (Command Prompt)** run on the Windows machine. They use different syntax for your home folder: `$env:USERPROFILE` in PowerShell, `%USERPROFILE%` in Command Prompt.
- **Server** runs in an SSH session at the `ubuntu@<instance-name>:~$` prompt.
- **Console** runs at the Minecraft server's `>` prompt, inside tmux. No leading `/`.
- `<SERVER_IP>`, `<your-key>.key` and `<player>` are placeholders.

---

## Phase 1: Oracle Cloud console

No commands, just clicks. Recorded so it can be repeated.

### Budget alert (do this first on Pay As You Go)

Billing & Cost Management > Budgets > Create Budget: $1, alert to your email.

### Create the instance

Compute > Instances > Create instance.

| Section | Setting |
|---|---|
| Placement | AD-1. On `Out of capacity`, retry AD-2, then AD-3. |
| Capacity type | On-demand |
| Image | Canonical Ubuntu 24.04 (not Minimal) |
| Shape | Virtual machine > Ampere > VM.Standard.A1.Flex, 2 OCPU, 12 GB, burstable off. Check for the "Always Free-eligible" tag. |
| Security | Shielded instance off |
| Networking | Create new virtual cloud network, create new **public** subnet, private IPv4 automatic |
| SSH keys | Generate a key pair for me. Download **both** keys. |
| Storage | Custom boot volume size on, 100 GB, 10 VPU, in-transit encryption on |

### Add the public IP

The wizard greys out the public IP toggle when the subnet is created in the same step. After the instance shows Running:

Instance > Networking (or Attached VNICs) > the VNIC > IP administration (or IPv4 Addresses) > three dots on the private IP row > Edit > **Ephemeral public IP** > Update.

### Open port 25565 in the security list

VNIC page > subnet link > Security (or Security Lists) > Default Security List > Add Ingress Rules:

| Field | Value |
|---|---|
| Source CIDR | `0.0.0.0/0` |
| IP Protocol | TCP |
| Destination port range | `25565` |

Leave the existing port 22 rule alone.

---

## Phase 2: First SSH connection

### PC (PowerShell): put the key where SSH expects it

Move the downloaded private key into `C:\Users\<you>\.ssh\`. Create the folder if it does not exist.

### PC (Command Prompt): fix key permissions if SSH complains

Only needed on `UNPROTECTED PRIVATE KEY FILE`:

```
icacls "%USERPROFILE%\.ssh\<your-key>.key" /inheritance:r
icacls "%USERPROFILE%\.ssh\<your-key>.key" /grant:r "%USERNAME%":R
```

### PC: connect

```
ssh -i "$env:USERPROFILE\.ssh\<your-key>.key" ubuntu@<SERVER_IP>
```

Answer `yes` to the fingerprint prompt the first time.

---

## Phase 3: Prepare Ubuntu

### Server: updates and packages

```
sudo apt update && sudo apt upgrade -y
sudo apt install -y openjdk-21-jre-headless tmux unzip
java -version
```

Expect `openjdk version "21...`. If `apt upgrade` prints `Pending kernel upgrade!`, reboot after the firewall step.

### Server: open 25565 in iptables

Find the REJECT rule's line number first:

```
sudo iptables -L INPUT --line-numbers
```

On this image REJECT was line **5**. Insert the new rule at that number so it lands above REJECT:

```
sudo iptables -I INPUT 5 -m state --state NEW -p tcp --dport 25565 -j ACCEPT
sudo netfilter-persistent save
sudo iptables -L INPUT --line-numbers
```

The list should show `tcp dpt:25565` on line 5 and `REJECT` on line 6.

### Server: reboot for the new kernel

```
sudo reboot
```

Wait a minute, reconnect, and confirm the 25565 rule survived:

```
sudo iptables -L INPUT --line-numbers
```

---

## Phase 4: Install the server pack on Oracle

### PC (PowerShell): upload the server pack

Download the Craftoria **1.37.0 Server Pack** from CurseForge (Files tab). It must match the client version exactly.

```
scp -i "$env:USERPROFILE\.ssh\<your-key>.key" "$env:USERPROFILE\Downloads\Craftoria-Server-1.37.0.zip" ubuntu@<SERVER_IP>:~
```

### Server: unpack and inspect

```
mkdir -p ~/craftoria
unzip ~/Craftoria-Server-1.37.0.zip -d ~/craftoria
ls ~/craftoria
cat ~/craftoria/server-setup-config.yaml
```

The folder holds only `README.md`, `server-icon.png`, `server-setup-config.yaml`, `startserver.bat` and `startserver.sh`. The mods are downloaded on first run.

### Server: set RAM

```
sed -i 's/maxRam: 5G/maxRam: 8G/; s/minRam: 3G/minRam: 8G/; s/autoRestart: false/autoRestart: true/' ~/craftoria/server-setup-config.yaml
grep -E "maxRam|minRam|autoRestart" ~/craftoria/server-setup-config.yaml
```

`autoRestart: true` was later reversed when systemd took over (Phase 11).

### Server: first run inside tmux

Run these one line at a time. Pasting all of them at once only runs the first, because `tmux new` opens a fresh window.

```
chmod +x ~/craftoria/startserver.sh
tmux new -s mc
```

Then, inside tmux:

```
cd ~/craftoria
./startserver.sh
```

Accept the EULA when asked. Downloading 560 mods and installing NeoForge takes 5 to 15 minutes. Wait for `[co.he.se.ServerStarted/]: Server Started!`.

### Console: stop it

```
stop
```

If it prints `Restarting server in 10 seconds`, press Ctrl+C during the countdown.

### Server: delete the throwaway world

```
rm -rf ~/craftoria/world
```

Detach from tmux: hold Ctrl, tap B, release both, tap D.

---

## Phase 5: Install the same pack on the PC (for pregeneration)

### PC (Command Prompt): unpack

```
mkdir C:\MCServer\Craftoria
tar -xf "%USERPROFILE%\Downloads\Craftoria-Server-1.37.0.zip" -C C:\MCServer\Craftoria
dir C:\MCServer\Craftoria
```

In PowerShell, replace `%USERPROFILE%` with `$env:USERPROFILE`.

### PC (Command Prompt): find Java 21

The PC also had Java 17, listed first on PATH.

```
where java
```

### PC: edit the config

```
notepad C:\MCServer\Craftoria\server-setup-config.yaml
```

Change these lines, keeping the two-space indent:

```
  maxRam: 10G
  minRam: 10G
  forcedJavaPath: "C:/Program Files/Eclipse Adoptium/jre-21.0.13.9-hotspot/bin/java.exe"
```

Use your own path from `where java`, with forward slashes, in quotes.

### PC (Command Prompt): first run

```
cd /d C:\MCServer\Craftoria
startserver.bat
```

Accept the EULA. When it reaches `Server Started!`, type `stop`, then:

```
rmdir /s /q C:\MCServer\Craftoria\world
```

---

## Phase 6: Find the extra mods

### PC (PowerShell): mods in the client profile that the server lacks

```
Compare-Object (Get-ChildItem "C:\MCServer\Craftoria\mods" -Name) (Get-ChildItem "$env:USERPROFILE\curseforge\minecraft\Instances\<profile>\mods" -Name -Filter *.jar) | Where-Object SideIndicator -eq '=>' | Select-Object -ExpandProperty InputObject
```

### PC (PowerShell): the reverse

```
Compare-Object (Get-ChildItem "C:\MCServer\Craftoria\mods" -Name) (Get-ChildItem "$env:USERPROFILE\curseforge\minecraft\Instances\<profile>\mods" -Name -Filter *.jar) | Where-Object SideIndicator -eq '<=' | Select-Object -ExpandProperty InputObject
```

ServerStarter saves filenames URL-encoded (`%2b` for `+`, `%20` for space). Decode before comparing, or most of the pack looks mismatched when it is not.

### PC (PowerShell): newest jars in the profile

Useful right after installing something through CurseForge:

```
Get-ChildItem "$env:USERPROFILE\curseforge\minecraft\Instances\<profile>\mods" -Filter *.jar | Sort-Object LastWriteTime -Descending | Select-Object -First 5 Name
```

---

## Phase 7: Pregenerate the world on the PC

### PC (PowerShell): copy the extra server-side mods

```
cd "$env:USERPROFILE\curseforge\minecraft\Instances\<profile>\mods"
Copy-Item fairylights-neoforge-1.21.1-1.3.1.jar, integratedcrafting-1.21.1-neoforge-1.8.1.jar, integratedterminals-1.21.1-neoforge-1.11.2.jar, inventorysorter-1.21.1-24.0.24.jar, trashslot-neoforge-1.21.1-21.1.11.jar, Twigs-1.21.1-3.1.2.jar, Chunky-NeoForge-1.4.23.jar C:\MCServer\Craftoria\mods\
```

### PC (PowerShell): start the PC server

```
cd C:\MCServer\Craftoria
.\startserver.bat
```

Reaching `Server Started!` also proves the extra mods load together.

### Console (PC server): pregenerate

Overworld:

```
chunky radius 1500
chunky start
```

Then expand. Chunky skips what is already generated:

```
chunky radius 3000
chunky start
```

Nether:

```
chunky world minecraft:the_nether
chunky radius 1000
chunky start
```

Pause and resume if needed: `chunky pause`, `chunky continue`. When done, `stop`.

### PC (PowerShell): pack the world

```
cd C:\MCServer\Craftoria
tar -czf world.tar.gz world
```

---

## Phase 8: Move the world and mods to Oracle

### PC (PowerShell): upload

```
scp -i "$env:USERPROFILE\.ssh\<your-key>.key" C:\MCServer\Craftoria\world.tar.gz ubuntu@<SERVER_IP>:~
cd "$env:USERPROFILE\curseforge\minecraft\Instances\<profile>\mods"
scp -i "$env:USERPROFILE\.ssh\<your-key>.key" fairylights-neoforge-1.21.1-1.3.1.jar integratedcrafting-1.21.1-neoforge-1.8.1.jar integratedterminals-1.21.1-neoforge-1.11.2.jar inventorysorter-1.21.1-24.0.24.jar trashslot-neoforge-1.21.1-21.1.11.jar Twigs-1.21.1-3.1.2.jar Chunky-NeoForge-1.4.23.jar ubuntu@<SERVER_IP>:~/craftoria/mods/
```

### Server: stop auto-restart while moving files

If the server is running, `stop` it in the console and Ctrl+C the restart countdown. Then:

```
sed -i 's/autoRestart: true/autoRestart: false/' ~/craftoria/server-setup-config.yaml
```

### Server: replace the world

```
rm -rf ~/craftoria/world
tar -xzf ~/world.tar.gz -C ~/craftoria
ls ~/craftoria
ls ~/craftoria/mods | grep -i -E "twigs|chunky|fairy|trashslot"
```

---

## Phase 9: Whitelist and first start

### Server: turn on the whitelist

```
sed -i 's/white-list=false/white-list=true/; s/enforce-whitelist=false/enforce-whitelist=true/' ~/craftoria/server.properties
grep -E "white-list|enforce-whitelist" ~/craftoria/server.properties
sed -i 's/autoRestart: false/autoRestart: true/' ~/craftoria/server-setup-config.yaml
```

### Server: start

```
tmux new -s mc
```

Then inside tmux:

```
cd ~/craftoria
./startserver.sh
```

### Console: add players

```
whitelist add <player>
whitelist add <other player>
op <player>
whitelist list
```

Join from the client at `<SERVER_IP>`.

---

## Phase 10: Client fixes

### Mod mismatch: add a mod to the server

The `Waystones2Waypoints2` channel error. PC (PowerShell):

```
cd "$env:USERPROFILE\curseforge\minecraft\Instances\<profile>\mods"
scp -i "$env:USERPROFILE\.ssh\<your-key>.key" xaeros_waystones_compatibility-NeoForge-1.21.1-2.1.0.jar ubuntu@<SERVER_IP>:~/craftoria/mods/
```

Then restart the server.

### Missing CC: Tweaked after a profile import

PC (PowerShell), on the machine that has it:

```
Get-ChildItem "$env:USERPROFILE\curseforge\minecraft\Instances\<profile>\mods" -Filter *.jar | Where-Object Name -match "cc|computer|tweaked" | Select-Object Name
```

Copy `cc-tweaked-1.21.1-forge-1.120.2.jar` into the new profile's `mods` folder (CurseForge > three dots > Open Folder).

### Read the client log when a disconnect screen fills the window

```
%USERPROFILE%\curseforge\minecraft\Instances\<profile>\logs\latest.log
```

Search for `disconnect` or `Failed`. Set GUI Scale to 1 and press F2 to screenshot an error that is too long to read.

### Server: see what the server saw during a failed login

```
grep -n -i -E "<player>|Disconnecting|lost connection|verify" ~/craftoria/logs/latest.log | tail -20
```

---

## Phase 11: Tuning

### Server: Aikar's flags

Stop the server first. Paste as one block:

```
python3 - <<'PY'
p = '/home/ubuntu/craftoria/server-setup-config.yaml'
flags = ["-XX:+ParallelRefProcEnabled", "-XX:MaxGCPauseMillis=200",
         "-XX:+UnlockExperimentalVMOptions", "-XX:+DisableExplicitGC",
         "-XX:+AlwaysPreTouch", "-XX:G1NewSizePercent=30",
         "-XX:G1MaxNewSizePercent=40", "-XX:G1HeapRegionSize=8M",
         "-XX:G1ReservePercent=20", "-XX:G1HeapWastePercent=5",
         "-XX:G1MixedGCCountTarget=4", "-XX:InitiatingHeapOccupancyPercent=15",
         "-XX:G1MixedGCLiveThresholdPercent=90", "-XX:G1RSetUpdatingPauseTimePercent=5",
         "-XX:SurvivorRatio=32", "-XX:+PerfDisableSharedMem", "-XX:MaxTenuringThreshold=1"]
s = open(p).read()
old = '    - "-XX:+UseG1GC"\n'
assert old in s, "G1GC line not found, nothing changed"
open(p, 'w').write(s.replace(old, old + ''.join(f'    - "{f}"\n' for f in flags), 1))
print("flags added")
PY
grep -A 19 "javaArgs" ~/craftoria/server-setup-config.yaml
```

Python instead of a text editor, because YAML breaks on wrong indentation.

### Server: confirm the flags are live

```
ps aux | grep -c "AlwaysPreTouch"
```

2 or more means the running server has them.

### Server: load alert (later disabled, see incidents)

Install the script from `server/mc-monitor.sh`, then:

```
chmod +x ~/mc-monitor.sh
(crontab -l 2>/dev/null; echo "* * * * * /home/ubuntu/mc-monitor.sh") | crontab -
crontab -l
```

Test that tmux can reach the console (run in the server shell, not in game chat):

```
tmux send-keys -t mc "say monitor test" Enter
```

---

## Phase 12: Move to systemd

After [incident 1](incidents.md).

### Server: hand restarts to systemd

```
sed -i 's/autoRestart: true/autoRestart: false/' ~/craftoria/server-setup-config.yaml
```

### Server: install the service

Contents are in `server/systemd/craftoria.service`.

```
sudo tee /etc/systemd/system/craftoria.service > /dev/null < craftoria.service
sudo systemctl daemon-reload
sudo systemctl enable --now craftoria
sudo systemctl status craftoria --no-pager
```

The original install pasted the unit with a heredoc. Either works.

---

## Phase 13: Fixes after the nightly restarts

After [incident 3](incidents.md).

### Server: stop updates from restarting the server

```
sudo tee /etc/needrestart/conf.d/craftoria.conf > /dev/null <<'EOF'
$nrconf{override_rc}{qr(^craftoria\.service$)} = 0;
EOF
```

### Server: move updates out of play hours

```
sudo mkdir -p /etc/systemd/system/apt-daily-upgrade.timer.d /etc/systemd/system/apt-daily.timer.d
printf '[Timer]\nOnCalendar=\nOnCalendar=*-*-* 10:00\nRandomizedDelaySec=0\n' | sudo tee /etc/systemd/system/apt-daily-upgrade.timer.d/override.conf
printf '[Timer]\nOnCalendar=\nOnCalendar=*-*-* 09:30\nRandomizedDelaySec=0\n' | sudo tee /etc/systemd/system/apt-daily.timer.d/override.conf
sudo systemctl daemon-reload
systemctl list-timers apt-daily* --no-pager
```

### Server: give the watchdog 3 minutes

```
sed -i 's/^max-tick-time=.*/max-tick-time=180000/' ~/craftoria/server.properties
grep max-tick-time ~/craftoria/server.properties
```

### Server: remove the load alert from cron

After [incident 4](incidents.md).

```
crontab -l | grep -v mc-monitor | crontab -
crontab -l
```

---

## Diagnostic commands used along the way

| Question | Command |
|---|---|
| Did the VM reboot? | `uptime` |
| Is Java running? | `pgrep -af java` |
| Is the tmux session there? | `tmux ls` |
| Service state | `sudo systemctl status craftoria --no-pager \| head -5` |
| Is it ready? | `grep "ServerStarted/]: Server Started" ~/craftoria/logs/latest.log` |
| Last log lines | `tail -n 30 ~/craftoria/logs/latest.log` |
| Newest crash reports | `ls -t ~/craftoria/crash-reports \| head -3` |
| Why it crashed | `grep -m1 -A4 "^Description" ~/craftoria/crash-reports/<file>` |
| What else ran at that time | `journalctl --since "<UTC start>" --until "<UTC end>" --no-pager \| grep -v -i minecraft \| tail -40` |
| Service history | `journalctl -u craftoria -n 30 --no-pager` |
| Was it killed for memory? | `sudo dmesg -T \| grep -i -E "killed process\|out of memory" \| tail -5` |
| Memory now | `free -m` |
| Is the updater running? | `systemctl is-active apt-daily-upgrade` |
| SSH sessions around a time | `journalctl --since "<start>" --until "<end>" --no-pager \| grep -i -E "ssh\|session\|disconnect"` |
| Force-stop a hung service | `sudo systemctl kill -s SIGKILL craftoria` |
