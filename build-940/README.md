# Build 940 production upgrade

Recipe for the VPS cutover from build 687 to build 940. It has not been applied. The running node is still `production-vps/`.

`Dockerfile.940-deploy` builds Debian 13 (trixie), pins `git://scm.dxcluster.org/spider` at `83bb14958536748a81ba22bb205536ab761250d1`, and seeds official bad lists into `/spider/initial_data`. It copies `entrypoint.sh`.

`docker-compose.940.yml` keeps every live host port and adds `127.0.0.1:17381:17381` for the DXWeb Admin relay. It does not publish 7381. Bind mounts keep production `local/`, `local_data/`, `connect/`, and `local_cmd/`, and add `filter/`, `msg/`, and `scripts/`. IPv6 uses the same subnets as the live compose (`172.28.0.0/16`, `fd00:172:28::/64`). Restart policy is `unless-stopped`.

`scripts/startup` is the packaged node startup script. After the cutover seeds host `scripts/` from the container backup, install this file as `/home/sysop/dxspider-prod/scripts/startup` (bind-mounted to `/spider/scripts/startup`). DXSpider runs it automatically at every cluster start. See `docs/DEPLOY_BUILD940_VPS.md` §4.

`entrypoint.sh` starts loopback `sshd` for the Admin Linux terminal, ttyd on 8080, DXWeb Admin on `127.0.0.1:7381` after port 27754 is up, and the relay on `17381`. `WEB_PASS` is `????????`. Replace that placeholder before building, as described in `docs/DEPLOY_BUILD940_VPS.md` §1b. The same placeholder is in the sandbox entrypoints and in the build 687 Dockerfiles. Do not commit the real password.

`Caddyfile` is the host site for `https://w3lpl.net/`. Replace `replace-me@example.com` before installing it as `/etc/caddy/Caddyfile`. Caddy runs on the VPS, not in the container. §3b’s path / Linux firewall check covers TCP 80 and 443 (and hPanel only if that panel firewall is enabled). Do not publish 7381. The full port list is in `docs/DEPLOY_BUILD940_VPS.md` §3b.

`local_cmd/crontab` keeps the six production `connect` jobs and adds an example schedule for bad lists, CTY.DAT, and the US callsign database (USDB). The clock times are an example. Change them. A sysop can also change how often each group runs. Upstream asks each node to pick its own bad-list minute between 15 and 40, other than the sample minute 24, and not to assume a later job starts after a download finishes. In the example, bad lists run once a day in the 06:00 UTC hour and load at 06:50 UTC, CTY.DAT is daily at 03:00 UTC, and USDB is weekly on Monday at 07:00 UTC. Keplerian elements and `set/external_ip` are left out. See `docs/DEPLOY_BUILD940_VPS.md` §1a.

## Documents

| File | What it records |
|------|-----------------|
| `docs/DEPLOY_BUILD940_VPS.md` | Cutover steps, what to keep, what is new, rollback. Paths in that note are the working copies it was written against. |
| `docs/Upgrade.md` | Production port map, the sandbox HTTPS check, and the upgrade relay plus host Caddy. |
| `docs/CURRENT_HOSTINGER.md` | Read-only snapshot of the live host and the pointer at this upgrade. |

The DXWeb public server on port 7380 is not installed and is not published.
