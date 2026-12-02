## hostmand — Hostname Manager

Manage `hostname,ip,type,port` inventory. Backup `inventory.csv` manually or continuously as a daemon (background / systemd). Recommended: create a new VM for backing up all system configs.


## First Setup

```
sudo apt install sshpass
# [WARN] sshpass not found - password auth may fail. Install: apt install sshpass

sudo bash install.sh
# edit /opt/hostmand/.env and /opt/hostmand/inventory.csv

sudo systemctl enable --now hostmand
sudo systemctl status hostmand
sudo journalctl -u hostmand -f
```

Stop / restart via systemd:

```
sudo systemctl stop hostmand
sudo systemctl restart hostmand
```

> Do not run `hostmand start` and systemd at the same time — they will both try to back up. Pick one.

## CLI

`hostmand status` is for checking the daemon only, it does not show the host list. Use `hostmand list` to see hosts.

```
hostmand add 192.168.1.10 22 server1 server    # add host
hostmand list                                  # show all hosts
hostmand connect router1                       # SSH to host
hostmand delete switch1                        # delete host
hostmand edit router1                          # edit 1 host
hostmand backup                                # backup once
hostmand backup list                           # list backups
hostmand clear                                 # delete all hosts (type YES)
hostmand status                                # check daemon only

hostmand run                                   # backup once (default daemon job)
hostmand daemon                                # loop forever in foreground (for systemd)
hostmand start                                 # daemon in background
hostmand stop
hostmand restart
hostmand status
hostmand help
```

`add` asks interactively if arguments are missing, in order: IP, Port, Hostname, Type.
`edit <hostname-or-ip>` keeps current value on empty Enter.
`clear` only runs if you type exactly `YES`.
`connect` uses 1 user from `.env` for all devices. If `SSH_PASSWORD` is set, uses `sshpass -e ssh -p <port> ${SSH_USER}@<ip>`, else plain `ssh` (will ask for password). Password is never printed in `status` / logs.

## Structure Data

```
/opt/hostmand/                 # hostmand HOME, all config & output live here
├── hostmand                   # main application file
├── .env                       # active config (created from .env.example)
├── .env.example               # template, for reference
├── inventory.csv              # active host list
├── backups/                   # backup output, created automatically
├── logs/                      # daemon log, created automatically
└── hostmand.pid               # daemon PID, created on start, removed on stop

/usr/local/bin/hostmand        # symlink -> /opt/hostmand/hostmand
/etc/systemd/system/hostmand.service
```

## Inventory CSV

```
hostname,ip,type,port
server1,192.168.1.10,server,22
router1,192.168.1.1,router,22
switch1,192.168.1.2,switch,22
```

Supported `type`: `server`, `router`, `switch`. Default `server`.

- `hostname` unique, `ip` unique.
- `port` number, default `22`.
- Only 4 columns: `hostname,ip,type,port`. No `user` / `description` / `bastion` columns.

## Output

```
backups/hosts-20261202-143000-manual.csv
backups/hosts-20261202-143000-daemon.csv
logs/hostmand.log
```

A backup `hosts-YYYYMMDD-HHMMSS-<reason>.csv` is created before `add`, `delete`, `edit`, `clear`, and by daemon. Max `MAX_BACKUPS` (default `20`) kept, oldest removed. If the old header is wrong, the old file is backed up and the header is fixed.

## .env - STATE: SINGLE-USER

`.env` is for **1 user to login to all devices only**. No per-host user / password. `inventory.csv` has no user column.

```
# STATE: SINGLE-USER - 1 user to log into all devices only
AUTH_MODE=single-user
SSH_SINGLE_USER=true

# 1 user for all devices
SSH_USER=student
SSH_PASSWORD=ChangeMe123!

BACKUP_INTERVAL=86400  # seconds, daemon loop
MAX_BACKUPS=20
```

Check daemon:

```
hostmand status
# Daemon: RUNNING (systemd active)
# Interval: 86400s
# Log: /opt/hostmand/logs/hostmand.log
# PID file: /opt/hostmand/hostmand.pid
# Systemd: active
```

Security: `.env` is `chmod 600`, in `.gitignore`, never committed. `hostmand status` never prints the password value. For `connect`, `sshpass` is required for auto-login, else `ssh` will ask for password.

See `.env.example` for full commented template.

## Cron (alternative to daemon)

If you prefer cron over daemon mode, use `run` only:

```
# Daily 02:00
0 2 * * * hostmand run >> /opt/hostmand/logs/cron.log 2>&1
```

## Support

* [:octocat: Follow me on GitHub](https://github.com/anggrdwjy)
* [🔔 Subscribe me on Youtube](https://www.youtube.com/@anggarda.wijaya)

## License

This project is licensed under the **MIT License**—it is free to use, modify, and distribute, including for commercial purposes, as long as you include the copyright notice and this license.

See the full file at [`LICENSE`](LICENSE).
