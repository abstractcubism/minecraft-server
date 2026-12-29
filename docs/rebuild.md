# Rebuild from scratch

Use this if the VM is lost. Needs a world backup from the PC. This is the short version. The full command list is in [setup-commands.md](setup-commands.md).

1. **Instance.** Ubuntu 24.04, VM.Standard.A1.Flex, 2 OCPU, 12 GB, burstable off, public subnet, 100 GB boot volume at 10 VPU. If the wizard cannot assign a public IP, add an ephemeral one on the VNIC after creation.
2. **Firewall.** Follow `server/firewall.md`.
3. **Packages.**
   ```
   sudo apt update && sudo apt upgrade -y
   sudo apt install -y openjdk-21-jre-headless tmux unzip
   ```
4. **Server pack.** Upload the Craftoria 1.37.0 server pack zip and unzip it to `~/craftoria`. Apply `server/java-args.yaml` to `server-setup-config.yaml`.
5. **First run.** `cd ~/craftoria && ./startserver.sh`, accept the EULA, wait for the ready line, then `stop` and delete `~/craftoria/world`.
6. **Mods.** Copy the extra jars from [mods-and-players.md](mods-and-players.md) into `~/craftoria/mods`.
7. **World.** Upload the backup and extract it as `~/craftoria/world`.
8. **Properties.** Apply `server/server.properties.changes`.
9. **Service.**
   ```
   sudo cp craftoria.service /etc/systemd/system/
   sudo systemctl daemon-reload
   sudo systemctl enable --now craftoria
   ```
10. **Update handling.** Copy `server/system/needrestart-craftoria.conf` to `/etc/needrestart/conf.d/craftoria.conf`, and each timer override to `/etc/systemd/system/<timer>.d/override.conf`. Then `sudo systemctl daemon-reload`.
11. **Whitelist.** `whitelist add` each player, `op` yourself.
