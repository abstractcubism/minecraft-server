# History

| Date | Change | Why |
|---|---|---|
| 2026-11-19 | Instance created after upgrading to Pay As You Go | Free-tier A1 capacity was full in all three ADs |
| 2026-11-19 | World pregenerated on the PC with Chunky, radius 3000 overworld and 1000 Nether, then uploaded | The i9 generates chunks far faster than 2 ARM cores |
| 2026-11-19 | Aikar's G1 flags, 8 GB fixed heap | Fewer garbage collection stutters |
| 2026-11-21 | Moved to a systemd service | The server died when an SSH window closed |
| 2026-11-21 | Monitor script got a startup guard | Its `say` during startup crashed the server via Advanced Peripherals |
| 2026-11-28 | Monitor removed from crontab | The guard matched a mod list line and the crash happened again |
| 2026-11-28 | `max-tick-time=180000` | Watchdog killed the server during heavy moments |
| 2026-11-28 | Ubuntu updates moved to 09:30 and 10:00 UTC, needrestart skips `craftoria` | Nightly updates restarted the server around 1:50 AM Eastern |

## Open items

- Pending kernel reboot.
- The stop step can hang on a half-loaded server. Should skip waiting when the server has not finished starting.
- `server/mc-monitor.sh` has the corrected guard but is not enabled.
- Confirm the $1 budget alert in Oracle Billing & Cost Management.
- Delete the unused VCN from the first instance attempt.
