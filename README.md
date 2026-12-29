# Craftoria Minecraft Server

A 560-mod Craftoria server running on Oracle Cloud's 2-core ARM free tier, plus the record of getting it there.

Start with the [build log](docs/build-log.md) for how it was set up and why, [setup commands](docs/setup-commands.md) for every command in order, and [incidents](docs/incidents.md) for every outage and what it changed. The rest is the operating manual.

## At a glance

| Item | Value |
|---|---|
| Host | Oracle Cloud, `<instance-name>`, Pay As You Go account |
| Shape | VM.Standard.A1.Flex, 2 ARM OCPU, 12 GB RAM, 100 GB boot volume |
| OS | Ubuntu 24.04 (aarch64) |
| Address | `<SERVER_IP>:25565` |
| Pack | Craftoria 1.37.0 on NeoForge 21.1.249 |
| Server folder | `~/craftoria` |
| Java | OpenJDK 21, 8 GB heap, Aikar's G1 flags |
| Runs as | systemd service `craftoria`, in tmux session `mc` |
| Whitelist | the server owner (op) and invited friends |

## Quick commands

Connect (PowerShell):

```
ssh -i "$env:USERPROFILE\.ssh\<your-key>.key" ubuntu@<SERVER_IP>
```

On the server:

| Task | Command |
|---|---|
| Status | `sudo systemctl status craftoria --no-pager \| head -5` |
| Start | `sudo systemctl start craftoria` |
| Stop | `sudo systemctl stop craftoria` |
| Restart | `sudo systemctl restart craftoria` |
| Ready to join? | `grep "ServerStarted/]: Server Started" ~/craftoria/logs/latest.log` |
| Console | `tmux attach -t mc`, leave with Ctrl+B then D |

Startup takes about 5 minutes. "Connection refused" during that time is normal.

## Repo layout

| Path | What it is |
|---|---|
| [docs/setup-commands.md](docs/setup-commands.md) | Every command, in order, from empty Oracle account to running server |
| [docs/build-log.md](docs/build-log.md) | Setup from zero: host choice, wizard, firewall, pregeneration, first join |
| [docs/incidents.md](docs/incidents.md) | Postmortems for every outage |
| [docs/operations.md](docs/operations.md) | Connecting, copying files, running the server, backups |
| [docs/troubleshooting.md](docs/troubleshooting.md) | Known failures and their fixes |
| [docs/mods-and-players.md](docs/mods-and-players.md) | Extra mods, adding mods, onboarding a player |
| [docs/rebuild.md](docs/rebuild.md) | Rebuilding the server from scratch with the files below |
| `server/systemd/craftoria.service` | systemd unit |
| `server/system/` | needrestart exclusion and apt timer overrides |
| `server/java-args.yaml` | RAM and JVM flags for `server-setup-config.yaml` |
| `server/server.properties.changes` | Lines changed from defaults |
| `server/firewall.md` | Oracle security list and iptables rule |
| `server/mc-monitor.sh` | In-game load alert. Disabled. |

## Not in this repo

The SSH key, the world, and mod jars. The key stays only on the PC. The world is backed up separately. Mods are listed in [docs/mods-and-players.md](docs/mods-and-players.md) and come from CurseForge.

## Placeholders

This repo is public, so personal details are replaced:

| Placeholder | Meaning |
|---|---|
| `<SERVER_IP>` | The instance's public IP |
| `<your-key>.key` | Your private SSH key file. Never commit it. |
| `<instance-name>` | The Oracle instance hostname |

## Open items

- The stop step can hang on a half-loaded server. It should skip waiting when the server has not finished starting.
- `server/mc-monitor.sh` has the corrected ready check but is not enabled.
- Delete the unused VCN from the first instance attempt.
