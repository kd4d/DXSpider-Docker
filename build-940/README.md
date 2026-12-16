# Build 940 production upgrade

Recipe for the VPS cutover from build 687 to build 940. It has not been applied. The running node is still `production-vps/`.

`Dockerfile.940-deploy` builds Debian 13 (trixie), pins `git://scm.dxcluster.org/spider` at `83bb14958536748a81ba22bb205536ab761250d1`, and seeds official bad lists into `/spider/initial_data`. It copies `entrypoint.sh`.

`docker-compose.940.yml` keeps every live host port and adds `127.0.0.1:17381:17381` for the DXWeb Admin relay. It does not publish 7381. Bind mounts keep production `local/`, `local_data/`, `connect/`, and `local_cmd/`, and add `filter/`, `msg/`, and `scripts/`. IPv6 uses the same subnets as the live compose (`172.28.0.0/16`, `fd00:172:28::/64`). Restart policy is `unless-stopped`.

`scripts/startup` is the packaged node startup script. After the cutover seeds host `filter/`, `msg/`, and `scripts/` from the stamped VPS backup, install this file as `/home/sysop/dxspider-prod/scripts/startup` (bind-mounted to `/spider/scripts/startup`). Keep the file **LF-only** (see repo `.gitattributes`). DXSpider runs it automatically at every cluster start. See `docs/DEPLOY_BUILD940_VPS.md` §4.

`entrypoint.sh` starts loopback `sshd` for the Admin Linux terminal, ttyd on 8080 (**HTTP Basic** `sysop` + `WEB_PASS`), DXWeb Admin on `127.0.0.1:7381` after port 27754 is up, and the relay on `17381`. `WEB_PASS` is `????????`. Replace that placeholder before building (§1b). After 940 is up, set the DXSpider password for `W3LPL-9` to the same string (§7c) so `https://w3lpl.net/` Admin login works. Do not commit the real password.

`Caddyfile` is the host site for `https://w3lpl.net/`. Put a real ACME `email` in place of `replace-me@example.com` before installing as `/etc/caddy/Caddyfile` (needs sudo/`apt` on the host). Caddy runs on the VPS, not in the container. §3b’s path / Linux firewall check covers TCP 80 and 443 (hPanel only if enabled). Do not publish 7381. See `docs/DEPLOY_BUILD940_VPS.md` §3b / §7c. Admin Registration `registration_unavailable` with stock `$reg_enable` off is expected (§7d); not part of cutover enablement.

`local_cmd/crontab` keeps the six production `connect` jobs and adds an example schedule for bad lists, CTY.DAT, and the US callsign database (USDB). The clock times are an example. Change them. A sysop can also change how often each group runs. Upstream asks each node to pick its own bad-list minute between 15 and 40, other than the sample minute 24, and not to assume a later job starts after a download finishes. In the example, bad lists run once a day in the 06:00 UTC hour and load at 06:50 UTC, CTY.DAT is daily at 03:00 UTC, and USDB is weekly on Monday at 07:00 UTC. Keplerian elements and `set/external_ip` are left out. See `docs/DEPLOY_BUILD940_VPS.md` §1a.

## Documents

| File | What it records |
|------|-----------------|
| `docs/DEPLOY_BUILD940_VPS.md` | Cutover steps, what to keep, what is new, rollback. Paths in that note are the working copies it was written against. |
| `docs/Upgrade.md` | Production port map, the sandbox HTTPS check, and the upgrade relay plus host Caddy. |
| `docs/CURRENT_HOSTINGER.md` | Read-only snapshot of the live host and the pointer at this upgrade. |

The DXWeb public server on port 7380 is not installed and is not published.
