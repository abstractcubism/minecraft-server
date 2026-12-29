# Operations

## Connect

Command Prompt:

```
ssh -i "%USERPROFILE%\.ssh\<your-key>.key" ubuntu@<SERVER_IP>
```

PowerShell:

```
ssh -i "$env:USERPROFILE\.ssh\<your-key>.key" ubuntu@<SERVER_IP>
```

`%USERPROFILE%` only works in Command Prompt. `$env:USERPROFILE` only works in PowerShell. The `\` before `.ssh` is required. "Permission denied (publickey)" almost always means the key path is wrong.

Which window am I in:

| Prompt | Where |
|---|---|
| `PS C:\` or `C:\Users\<you>>` | Your PC |
| `ubuntu@<instance-name>:~$` | Server shell |
| `>` | Minecraft console. Linux commands do not go here. |

## Copy files

PC to server (PowerShell):

```
scp -i "$env:USERPROFILE\.ssh\<your-key>.key" <file> ubuntu@<SERVER_IP>:~/craftoria/mods/
```

Server to PC:

```
scp -i "$env:USERPROFILE\.ssh\<your-key>.key" ubuntu@<SERVER_IP>:~/craftoria/<file> .
```

## Run the server

| Task | Command |
|---|---|
| Status | `sudo systemctl status craftoria --no-pager \| head -5` |
| Start | `sudo systemctl start craftoria` |
| Stop for real | `sudo systemctl stop craftoria` |
| Restart | `sudo systemctl restart craftoria` |
| Ready check | `grep "ServerStarted/]: Server Started" ~/craftoria/logs/latest.log` |
| Console | `tmux attach -t mc` |
| Leave console | Hold Ctrl, tap B, release both, tap D |
| In-game health | `/spark health`, `/spark tps` |

Rules:

- Use only the ready check above. A plain `grep "Server Started"` matches a mod named "Server Started" in the startup mod list.
- `stop` in the console restarts the server after 15 seconds, because the service has `Restart=always`. Use `systemctl stop` to really stop it.
- Do not restart while the server is still loading. The stop step hangs. See [troubleshooting](troubleshooting.md).

## Backups

Simple Backups writes world backups on the VM. If the Oracle account closes, they go with it. Copy them to the PC regularly.

Find the folder:

```
ls ~/craftoria | grep -i backup
```

Pull it down (PowerShell):

```
scp -r -i "$env:USERPROFILE\.ssh\<your-key>.key" ubuntu@<SERVER_IP>:~/craftoria/<backup folder> C:\MCServer\backups\
```

## Reboots

Safe at any time nobody is on. systemd starts the server again on boot.

```
sudo reboot
```
