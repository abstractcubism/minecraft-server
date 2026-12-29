#!/bin/bash
# In-game CPU/RAM alert. DISABLED: not in crontab.
# The old version crashed the server by sending "say" during startup.
# This version only runs after the real ready line appears in the log.
# To enable: (crontab -l; echo "* * * * * /home/ubuntu/mc-monitor.sh") | crontab -

LOG=/home/ubuntu/craftoria/logs/latest.log
grep -q "ServerStarted/]: Server Started" "$LOG" || exit 0

SESSION=mc
CPU_LIMIT=90
MEM_MIN_MB=800
COOLDOWN=600
STATE=/tmp/mc-monitor-last

cpu=$(vmstat 5 2 | tail -1 | awk '{print 100-$15}')
avail=$(free -m | awk '/Mem:/ {print $7}')
now=$(date +%s)
last=$(cat "$STATE" 2>/dev/null || echo 0)

if (( (cpu >= CPU_LIMIT || avail <= MEM_MIN_MB) && now - last >= COOLDOWN )); then
  tmux send-keys -t "$SESSION" "say [Monitor] Server under load: CPU ${cpu}%, ${avail}MB RAM free" Enter
  echo "$now" > "$STATE"
fi
