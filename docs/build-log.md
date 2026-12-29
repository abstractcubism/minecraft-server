# Build log

How this server went from "how much RAM should I give Craftoria" to a running Oracle Cloud host, including the decisions that were not obvious and the dead ends.

## 1. Sizing the pack

Craftoria 1.37.0 is a NeoForge 1.21.1 kitchen-sink pack with 560 mods and a quest-driven progression. TeamAOF's own wiki recommends about 8 GB and warns that more invites longer garbage collection pauses. A bigger heap fills more slowly, but each collection has more to sweep, so you trade frequent short pauses for rare long freezes.

Decision: **8 GB heap**, on both the client and the server.

## 2. Picking a host

Oracle's Always Free ARM tier was the starting point. Two things had changed since most online guides were written:

- In June 2026 Oracle cut the free A1 allowance from 4 OCPU / 24 GB to **2 OCPU / 12 GB**. RAM is still enough for an 8 GB heap. CPU is the real limit: two ARM cores running 560 mods struggle when several people generate new chunks at once.
- A1 capacity is scarce. Free accounts get exactly one home region, chosen at signup and permanent.

Alternatives considered:

| Option | Why not (or not first) |
|---|---|
| Other free VMs (Oracle E2 Micro, GCP e2-micro, AWS free tier) | About 1 GB of RAM. Not enough for vanilla with friends. |
| Student credits (Azure $100, DigitalOcean $200) | A 12 to 16 GB VM burns through them in one or two months. DigitalOcean's student offer may have ended July 2026. |
| Hetzner | US prices went up in 2026. 4 vCPU / 16 GB in Ashburn was about $99/month. |
| Paid Minecraft host | About $24/month for 12 GB. Most reliable, least work. Kept as a fallback. |
| Hosting on the home PC | i9-12900K would run the pack far better than 2 ARM cores, but only while the PC is on. Kept as a fallback, with playit.gg or Tailscale since there was no router access. |

Decision: **Oracle in US East (Ashburn)**. Everyone playing is on the East Coast, and ping matters more for the people playing than the capacity odds did, given the plan below.

## 3. Getting an instance

All three Ashburn availability domains returned `Out of capacity for shape VM.Standard.A1.Flex`. The reliable fix is upgrading to **Pay As You Go**: resources inside the free limits stay free, paid accounts get capacity priority, and the account is less likely to be flagged by Oracle's fraud system, which the r/admincraft guide's comments describe deleting free accounts with no warning. After the upgrade the same request succeeded in AD-1.

Guardrail: a **$1 budget alert**, since on Pay As You Go a wrong shape costs real money.

## 4. The create-instance wizard

Defaults that had to change, and quirks that looked like problems but were not:

| Screen | Default | Changed to | Note |
|---|---|---|---|
| Image | Oracle Linux 9 | Canonical Ubuntu 24.04 (not Minimal) | Ubuntu commands, and `ubuntu` is the SSH user |
| Shape | A1.Flex, 1 OCPU, 6 GB | 2 OCPU, 12 GB, burstable off | Burstable only guarantees a fraction of each core. Minecraft needs steady CPU. |
| Networking | No VCN existed | New VCN + new **public** subnet | The public IPv4 toggle was greyed out because the subnet does not exist until creation. Added an ephemeral public IP on the VNIC afterward. |
| SSH keys | | Generate, download both | The private key is shown once |
| Storage | 46.6 GB | 100 GB at 10 VPU | Free up to 200 GB total. Balanced performance scales with size: about 6,000 IOPS at 100 GB versus about 2,800 at the default. Modded chunk I/O benefits. |
| Cost estimate | | Ignored | Showed $2 to $4/month. It is list price and does not subtract the free tier. |

Confidential computing was greyed out (not supported on A1) and shielded instance was left off.

## 5. Opening the port

Two firewalls, and both must allow TCP 25565:

1. **Oracle security list** on the subnet: ingress `0.0.0.0/0`, TCP, port 25565.
2. **iptables inside Ubuntu.** Oracle's Ubuntu images ship a `REJECT` rule. The new `ACCEPT` must be inserted **above** it. Most guides say line 6. On this image REJECT was on **line 5**, so inserting at 6 would have put the rule below REJECT, where it never matches. Always list the chain first:

```
sudo iptables -L INPUT --line-numbers
sudo iptables -I INPUT 5 -m state --state NEW -p tcp --dport 25565 -j ACCEPT
sudo netfilter-persistent save
```

Voice chat (UDP 24454) was left closed. Nobody wanted it.

The first `apt upgrade` installed a new kernel, so the VM was rebooted before going further.

## 6. The server pack

The Craftoria server zip contains **no mods**. It is a ServerStarter pack: `startserver.sh` reads `server-setup-config.yaml`, downloads the 1.37.0 pack and NeoForge 21.1.249, and skips client-only mods listed under `ignoreProject` (Iris, Sodium and similar). Changes made before the first run:

- `maxRam` / `minRam` from 5G / 3G to **8G / 8G**. A fixed heap avoids resizing stalls and keeps memory use above Oracle's idle-reclaim threshold.
- `autoRestart` on at first. Later turned off when systemd took over.

First launch took **283 seconds** on Oracle. The same pack on the home PC took **113**.

## 7. Worldgen on the fast machine

Worldgen only happens once, and it is the heaviest thing a modded server does. Generating it on 2 ARM cores while people explore is where lag comes from. So the world was built on the PC instead:

1. Ran the same server pack on the PC, with the Java path forced to Java 21 (the PC also had Java 17 first on PATH).
2. Added the extra mods (below) plus **Chunky**.
3. Deleted the throwaway first world so worldgen included every mod.
4. `chunky radius 1500`, then expanded to **3000** once the PC proved fast. Chunky skips chunks it already made. Then the Nether at radius 1000.
5. Stopped the server, `tar -czf world.tar.gz world`, uploaded with `scp`, extracted into `~/craftoria/world`.

The rule that matters: **the server's mods folder must match the one the world was generated with.** Blocks from a missing mod vanish.

One snag: while unpacking, commands typed at the `>` prompt went to the Minecraft console instead of the shell, because ServerStarter's auto-restart had brought the server back up after `stop`. Fix: Ctrl+C during the 10-second restart countdown, and turn `autoRestart` off while moving files.

## 8. Which mods were actually added

The edited client profile was diffed against the server's mods folder with PowerShell `Compare-Object`. The first pass looked alarming: core mods like Curios and EMI appeared to differ. They did not. ServerStarter saves filenames **URL-encoded** (`+` becomes `%2b`, spaces become `%20`). Decoding the names showed every core mod matched, and only 12 were genuinely added. Those were sorted into:

- **Server and client** (adds blocks or networking): Fairy Lights, Integrated Crafting, Integrated Terminals, Inventory Sorter, TrashSlot, then Twigs.
- **Client only**: Ambient Environment, Rustling Leaves, Visuality, xmmp, plus a few that turned out not to be client-only (see section 10).

None of the original server-side additions changed worldgen, so there was no rush. Twigs did, which is why it went in before pregeneration.

## 9. Getting the first player in

Three separate problems stacked on top of each other:

1. **Client would not launch.** XaeroPlus needed newer Xaero map versions than 1.37.0 ships, and Studious Keybinds needed NeoForge 21.1.256. Both disabled. Upgrading NeoForge on the client was not an option, since it must match the server.
2. **Disconnect five seconds into joining, with a wall of HTML on screen.** The page title was `Service unavailable`. That HTML came from **Mojang's session server**, not this server: the client asks Mojang to verify the account before it ever talks to the server. Evidence: the server log showed `lost connection: Disconnected` during login with no rejection of its own, and vanilla Minecraft could still join Hypixel. It came and went for about an hour. Rapid retries may have made it worse. Turning off the whitelist would not have helped, since the whitelist check happens after Mojang's. `online-mode=false` was never on the table.
3. **`Channel w2w2:waystone_activated ... missing on the server side`.** Xaero's Waystones Compatibility had been sorted as client-only. It needs the server too. Copied the jar up and restarted.

Moving to the laptop added a fourth: the CurseForge profile import skipped **CC: Tweaked**, because some authors block third-party downloads. Two mods that depend on it refused to load until the jar was copied over by hand. Every new player needs that same manual step.

## 10. Tuning

- **Aikar's G1 flags** for shorter, more predictable garbage collection. `AlwaysPreTouch` claims all 8 GB at boot. These smooth memory stutters. They do nothing for CPU limits.
- **An in-game load alert** (`mc-monitor.sh`): cron every minute, `say` into the console via tmux when CPU passes 90% or available memory drops below 800 MB, with a 10-minute cooldown. It watches available OS memory rather than JVM heap use, because Java holds its heap and the OS shows it as used whether or not it is needed. This script later caused two crashes. See [incidents](incidents.md).

First real health check with one player: 20.0 TPS, about 22 ms median tick (of a 50 ms budget), 25% CPU, 4.6 of 8 GB heap.
