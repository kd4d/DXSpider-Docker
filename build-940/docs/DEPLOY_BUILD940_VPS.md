# Deploy DXSpider build 940 to w3lpl.net (Hostinger VPS)

Before building or uploading, replace the placeholder password in `entrypoint.sh`. See **§1b**. Do not commit the real password. This upgrade has not been applied to the live VPS.

Prepared 2026-12-05 after sandbox validation (Debian 13 / Perl 5.40 / commit `83bb1495`) and a live read-only check of `srv1849451` (`147.79.74.113`).

**This document is the runbook. It does not deploy by itself.** Follow the steps on the VPS as `sysop` (docker group). Keep a second SSH session ready.

---

## 0a. Local sandbox re-check (this PC, 2026-12-05; DXWeb Admin verified ~19:37 local)

Re-inspected the running Debian 13 container on this computer before relying on it for the VPS recipe.

| Check | Result |
|---|---|
| Compose project | `C:\Users\mbdev\Hamradio\Sandbox\docker\` |
| Container / image | `dxsandbox` → `dxsandbox/dxspider:940-trixie` (**Up**) |
| Container OS | **Debian GNU/Linux 13 (trixie)** |
| Perl / Mojolicious | **5.40.1** / **9.39** |
| Git remote / commit | `git://scm.dxcluster.org/spider` @ `83bb14958536748a81ba22bb205536ab761250d1` |
| `git describe` | `1.57-940-g83bb1495` |
| Telnet `127.0.0.1:7300` | `running DXSpider V1.57 build 940` ; `sh/ver` → `build 940 git: (HEAD/83bb1495[r]) using perl v5.40.1` |
| Listeners | 7300, 8001, 8080 up. DXWeb Admin listens on **127.0.0.1:7381** only. A relay listens on container **17381** |
| Host publish (sandbox only) | `127.0.0.1` gates: `23`, `7300`, `7373` → container 7300; `3607`, `8001` → container 8001; `8080`. Port **7381 is not published**. Caddy publishes `127.0.0.1:443` |
| DXWeb Admin | Checked again 2026-12-06. Browser `https://dxadmin.localhost/` loaded the Admin UI. That certificate is Caddy’s local CA, not Let’s Encrypt. Direct `http://127.0.0.1:7381/` from the host is closed |
| Sysop web auth | `W3LPL-9` priv 9 with DXSpider `passwd` set to the **same** value as the ttyd/`sysop` web-console password |
| Admin Linux terminal | Needs `/usr/bin/ssh` + loopback `sshd` on `127.0.0.1:22`; entrypoint starts sshd as root then drops to `sysop`; Unix password for `sysop` = web-console password |
| Isolation | Backend `internal: true`; **0** default routes in container |
| Bad lists in image | From `http://dxspider.dxcluster.net/download/`; marker `BADSPOTTER_W3LPL_OK`; **0** `W3LPL` in `initial_data` and `local_data` badspotter |
| USDB | `usdb.v1` present; `usdb.db` created (61,775,872 bytes) |
| `dxusers.db` | `integrity_check=ok`, **177,255** users |
| Crontab in volume | At this check: bad-list downloads at minutes 16, 18, 23, 26, 29, 30, 31, 37, 39, and 40 past 06:00 UTC, loads at **06:50 UTC**. The CTY.DAT and USDB example in §1a was not in that volume |

**Deployable recipe alignment:** production staging files `docker/Dockerfile.940-deploy` and `docker/docker-compose.940.yml` match this sandbox image lineage (trixie + scm + official bad lists + pin `83bb1495`), but use the **production** port map, bind mounts, `restart: unless-stopped`, and production `entrypoint.sh`.

---

## 0. Verified on the VPS (2026-12-05; re-check before cutover)

| Check | Result (2026-12-05) |
|---|---|
| Host OS | Debian 13 (trixie) |
| Project dir | `/home/sysop/dxspider-prod` |
| Container | `dxspider`, **Up**, image `dxspider-prod-dxspider` (build **687**, Debian **12**, commit `9b55f03f`) |
| Restart policy | `restart: unless-stopped` in compose **and** on the running container |
| Docker on boot | `docker.service` **enabled**, `active`, `WantedBy=multi-user.target` |
| Ports published | `23→7300`, `7300→7300`, `7373→7300`, `3607→8001`, `8001→8001`, `8080→8080` (IPv4+IPv6). **7381 is not published.** The 940 compose adds only `127.0.0.1:17381:17381`. Public Admin is Caddy on 443 |
| Bind mounts today | `local`, `local_data`, `connect`, `local_cmd` only — **not** `filter` / `msg` / `scripts` |
| `git://scm.dxcluster.org:9418` | Reachable; `mojo` HEAD = `83bb1495…` |
| Bad-list host | `http://dxspider.dxcluster.net/download/badspotter` → HTTP 200 |
| Live crontab | Production connect jobs only (no bad-list lines yet) |

**Reboot behaviour:** with `docker.service` enabled and the container `restart: unless-stopped`, a host reboot starts Docker, which brings `dxspider` back unless it was explicitly `docker stop`’d and left stopped. After this upgrade, keep `restart: unless-stopped` (already in `docker-compose.940.yml`).

---

## 1. What you are deploying

| Item | Value |
|---|---|
| Target build | DXSpider V1.57 **build 940**, git `83bb1495` |
| Code source | `git://scm.dxcluster.org/spider` (preferred / Dirk) |
| Bad lists at image build | `http://dxspider.dxcluster.net/download/` (**new** for this upgrade) |
| Container OS | Debian **13** (`trixie-slim`), Perl 5.40 |
| Crontab | Existing **connect** lines retained. §1a adds an example for bad lists, CTY.DAT, and USDB. Change those times. A sysop can also change the intervals. Keplerian elements and `set/external_ip` are left out |
| Ports | Production map (23 / 7300 / 7373 / 3607 / 8001 / 8080). Compose adds `127.0.0.1:17381:17381` only. Public Admin is host Caddy on **80** and **443** |
| DXWeb Admin | `entrypoint.sh` starts `admin.pl` on `127.0.0.1:7381` (`DXWEB_SCHEME=http`) and a relay on `17381`. Caddy on the host terminates TLS for `https://w3lpl.net/`. Login as `W3LPL-9` with the ttyd web-console password (priv ≥ 9 + password required) |

### Preserve vs new (read this before uploading)

| | Keep on the VPS (authoritative live data) | New / replaced by this upgrade |
|---|---|---|
| **`connect/`** | **Keep the files already on the VPS** at `/home/sysop/dxspider-prod/connect/` (`sk0mmr`, `sk1mmr`, `k1ttt`, `da0bcc-7`, `w1nr`, `sm7iun-1`). The upgrade does not read `production-vps/connect/` from the git repository. Those git copies are an archive, and two of them contain `????????`. | — |
| **`local/`** | **Keep.** `DXVars.pm`, `Listeners.pm`, node identity / listeners. | — |
| **`local_data/`** | **Keep.** Users DB, usdb, motd, spots, logs, existing local files. | Official **`bad*`** lists (seed from image `initial_data` and/or the example download). The example crontab can also refresh CTY.DAT and USDB. |
| **`local_cmd/crontab`** | **Keep** every existing `connect …` line (same schedule as 687). | Example bad-list, CTY.DAT, and USDB jobs (§1a). Change the times. Intervals in the example can be changed. |
| **`filter/`**, **`msg/`** | **Keep** (export from container before recreate; then bind-mount). | Compose now mounts them so rebuilds do not lose them. |
| **`scripts/`** | **Keep** (export from the container before recreate, then bind-mount). This is `/spider/scripts/` and any per-user scripts such as `n3gb`. | Compose mounts the host copy. After seeding from the backup, install packaged `build-940/scripts/startup` onto the host as `scripts/startup` (§4). DXSpider runs that file at every cluster start. |
| Image / entrypoint / compose | — | New Dockerfile (940 + openssh + bad\* seed), entrypoint (ttyd + loopback Admin + relay + loopback sshd), compose (`127.0.0.1:17381` only, filter/msg mounts). Host Caddy is separate (§3b). |

**Rule:** upgrade = new **code image** plus the §1a example crontab (bad lists, CTY.DAT, USDB). Production **configuration and `connect/` stay**. Change the example times.

### 1a. Example crontab (bad lists, CTY.DAT, USDB)

The clock times in this section are an example. Change them so your node is not on the same minutes as every other node. Each sysop can also change how often a group runs. Keep the `connect` lines already on the node. Keplerian elements and `set/external_ip` are left out of this example. A node with a fixed address has nothing for `set/external_ip` to update.

Upstream (`cmd/Commands_en.hlp` in the pinned tree) asks each node to pick its own bad-list download minute so nodes do not all fetch at once:

> Crontab example (choose a random minute between 15 and 40):
>
> `24 * * * * run_cmd('download http://dxspider.dxcluster.net/download/badip.*')`

The same help text says a later cron job must not assume the download has finished. Use a minute other than the sample minute **24**. Give each download its own minute.

**Bad lists.** The example runs once a day in the 06:00 UTC hour. Weekly is enough if you want a longer interval. Loads in the example are at **06:50 UTC**, after the 06:40 download.

| UTC | Job |
|-----|-----|
| 06:16 | `download .../badip.global` |
| 06:18 | `download .../baddx` |
| 06:23 | `download .../badword` |
| 06:26 | `download .../badspotter` |
| 06:29 | `download .../badip.vpn` |
| 06:30 | `download .../badw_regex` |
| 06:31 | `download .../badnode` |
| 06:37 | `download .../badip.torrelay` |
| 06:39 | `download .../badip.torexit` |
| 06:40 | `download .../badip.curated` |
| 06:50 | `load/badspotter`, `load/badnode`, `load/baddx`, `load/badwords`, `load/badip` |

**CTY.DAT.** The example is daily at 03:00 UTC. Change the hour, and lengthen the interval if you prefer. `create_prefix.pl` reads `local_data/cty.dat` and `local_data/wpxloc.raw` and writes `local_data/prefix_data.pl`. The reload command on this build is `load/prefixes`.

| UTC | Job |
|-----|-----|
| 03:00 | `download http://www.country-files.com/cty/cty.dat` |
| 03:02 | `download http://www.country-files.com/cty/wpxloc.raw` |
| 03:06 | `spawn("/spider/perl/create_prefix.pl")` |
| 03:09 | `load/prefixes` |

**USDB.** The FCC callsign database. `show/usdb` prints city and state. User records stay in `dxusers.db`. The example is weekly, Monday at 07:00 UTC. Weekday `0` is Sunday and `6` is Saturday. Change the day and the hour. `load/usdb` pauses the node for several minutes, so pick an hour when that pause is acceptable.

| UTC | Job |
|-----|-----|
| Monday 07:00 | `download https://ftp.w1nr.net/usdbraw.gz` |
| Monday 07:02 | `spawn("/spider/perl/create_usdb.pl /spider/local_data/usdbraw.gz")` |
| Monday 07:06 | `load/usdb` |
| Monday 07:09 | `spawn("rm -f /spider/local_data/usdbraw.gz")` |

The lines are in `spider/local_cmd/crontab` and in the sandbox seed `Hamradio/Sandbox/seed/local_cmd/crontab`. `crontab.prod-687-as-captured` stays connect-only. The sandbox volume check in §0a recorded the bad-list example only.

Local staging files (this PC):

| Local path | Role |
|---|---|
| `docker/Dockerfile.940-deploy` | New production Dockerfile (`openssh-client`/`openssh-server` for the Admin Linux terminal; seeds `bad*` into `initial_data` only). `EXPOSE` may list 7381; compose does not publish it |
| `docker/docker-compose.940.yml` | Production ports plus **`127.0.0.1:17381:17381`**. Does not publish 7381. Bind mounts preserve `connect`/`local`/`local_data` and add `filter`/`msg`. `unless-stopped` |
| `docker/entrypoint.sh` | Production ttyd + loopback **DXWeb Admin** + relay on 17381 + loopback **sshd**. Published with `WEB_PASS='????????'`. Replace that placeholder before upload (§1b). Deploy this file, not the sandbox copy |
| `docker/Caddyfile` | Host Caddy site for `w3lpl.net`. Replace `replace-me@example.com` before use (§3b). Installed on the VPS as `/etc/caddy/Caddyfile`, not inside the container |
| `spider/local_cmd/crontab` | Production **connect** jobs (unchanged) plus the §1a example (bad lists, CTY.DAT, USDB). Change the times |
| `spider/local_cmd/crontab.prod-687-as-captured` | Untouched pre-merge backup of connect-only crontab |
| `spider/connect/` on this PC, and `production-vps/connect/` in git | Archive only. The upgrade does not read either tree. The scripts that run are the ones already in `/home/sysop/dxspider-prod/connect/` |
| `spider/filter`, `spider/msg` | Captured copies to seed host bind mounts if VPS export is unavailable |
| `backups/dxspider-image-build-687.tar` | Local 687 image capture — `docker load` in §2 (integrity only) |
| `scripts/verify-local-687-image.ps1` | Helper for the §2 local image load check |

Sandbox reference (re-checked §0a, HTTPS re-checked 2026-12-06): `C:\Users\mbdev\Hamradio\Sandbox\` — proves Debian 13 / build 940 / scm / official bad lists / DXWeb Admin behind Caddy at `https://dxadmin.localhost/`. Isolation-only compose. Still deploy from the production `entrypoint.sh` and `Caddyfile`, not the sandbox copies.

### 1b. Replace the placeholder password

`entrypoint.sh` is published with a placeholder, not a live password:

```bash
WEB_PASS='????????'
```

Before any image build or upload, replace `????????` with the web-console password. That one assignment is the only password in the file. Do not commit the real value. The script then uses it in both places:

- ttyd on port 8080 — **HTTP Basic Auth** as `sysop` / `WEB_PASS` (`ttyd -c sysop:${WEB_PASS}`). This is a browser Basic dialog, not an HTML login form. Cached Basic credentials can make the site look “open.”
- the container Unix password for `sysop` (`chpasswd`), which the DXWeb Admin Linux terminal uses over loopback ssh

The same string must also become the DXSpider password for callsign **`W3LPL-9`** after 940 is up (§7c). The entrypoint does **not** set that cluster password; Admin UI login needs it.

Files that ship with this placeholder:

| File | When to edit it |
|---|---|
| `DXSpider\docker\entrypoint.sh` | Required. This is the file §4 uploads and `Dockerfile.940-deploy` copies into the image. |
| `build-940/entrypoint.sh` in DXSpider-Docker | Same text as the working copy. Edit it too if you build from the repository, and do not commit the real password. |
| `Hamradio\Sandbox\docker\entrypoint.sh` | Same placeholder. Set it to the same password before rebuilding the sandbox. |
| `sandbox-940-bookworm/entrypoint.sh` and `sandbox-940-trixie/entrypoint.sh` | Same placeholder, for a rebuild from the repository. Do not commit the real password. |

The build 687 Dockerfiles (`production-vps/Dockerfile` and `Dockerfile.live-build687`, and `DXSpider\docker\Dockerfile` / `Dockerfile.live-build687`) bake `sysop:????????` into an image recipe. Those files are not used for the 940 build. Leave them as placeholders unless you are rebuilding build 687.

After 940 is up, set the DXSpider password for `W3LPL-9` to this same value in the **same cutover pass** as the first Admin login (§7c). That cluster password is not stored in `entrypoint.sh`.

---

## 2. Pre-flight on your Windows PC

1. **§1b.** Confirm `entrypoint.sh` no longer contains `WEB_PASS='????????'`.
2. Confirm you can SSH:  
   `ssh -i Archive\Hostinger sysop@147.79.74.113`
3. Have enough free disk on the VPS for a full `local_data` backup (spots/logs can be large; exclude `debug` if short on space).
4. Announce a short outage (stop → build → up). Build needs several minutes and network to scm + dxspider.dxcluster.net.
5. **§3b.** On cutover day, take a new VPS backup, then make the host changes listed there. Run the §3b **path / Linux firewall check** for TCP **80** and **443** (listeners, host nft/iptables, on-box curl refuse vs external timeout, compare other open ports). Do not edit `/etc/nftables.conf` for this upgrade. Touch the Hostinger hPanel firewall **only if that panel firewall is enabled**.
6. **Verify the local 687 image tarball loads** (integrity only — do not run it as production). From the project root:

```powershell
# Expect ~165+ MB file from the 2026-12-02 capture
Get-Item .\backups\dxspider-image-build-687.tar | Select-Object Name, Length, LastWriteTime
docker load -i .\backups\dxspider-image-build-687.tar
docker images --format "table {{.Repository}}\t{{.Tag}}\t{{.ID}}\t{{.Size}}" | Select-String -Pattern "REPOSITORY|dxspider"
# Optional cleanup on this PC if you do not want the image kept:
# docker rmi dxspider-prod-dxspider:latest
```

Or run `.\scripts\verify-local-687-image.ps1`. A successful `docker load` is enough; **do not** rehearse a full rollback on the live VPS — if upgrade and rollback both fail, debug from the VPS backup artifacts.

---

## 3. On the VPS — backup while still running (687)

```bash
ssh -i Archive/Hostinger sysop@147.79.74.113
cd /home/sysop/dxspider-prod
STAMP=$(date -u +%Y%m%dT%H%MZ)
mkdir -p /home/sysop/backups
BACKUP=/home/sysop/backups/dxspider-pre-940-$STAMP
mkdir -p "$BACKUP"

# Project recipe + bind-mounted trees (connect/ + local/ are production config — back them up)
cp -a Dockerfile docker-compose.yml entrypoint.sh "$BACKUP/" 2>/dev/null || true
cp -a local connect local_cmd "$BACKUP/"

# Consistent user DB (preferred over copying dxusers.db hot)
docker exec dxspider perl -MDBI -e '
  my $src = DBI->connect("dbi:SQLite:dbname=/spider/local_data/dxusers.db","","",{RaiseError=>1});
  $src->sqlite_backup_to_file("/tmp/dxusers-backup.db");
'
docker cp dxspider:/tmp/dxusers-backup.db "$BACKUP/dxusers-backup.db"
docker exec dxspider rm -f /tmp/dxusers-backup.db

# Rest of local_data except bulky debug (adjust if you want logs/spots too)
mkdir -p "$BACKUP/local_data"
# Prefer tar here: this VPS may not have rsync. Live files can change mid-copy (tar exit 1 is OK).
tar -C local_data --exclude=debug --exclude=cluster.lck --exclude='dxusers.db-journal' -cf - . \
  | tar -C "$BACKUP/local_data" -xf - || true

# filter, msg, and scripts live only inside the container today — export before recreate
docker cp dxspider:/spider/filter "$BACKUP/filter"
docker cp dxspider:/spider/msg "$BACKUP/msg"
docker cp dxspider:/spider/scripts "$BACKUP/scripts"

# Save the running 687 image for rollback
docker tag dxspider-prod-dxspider:latest dxspider-prod-dxspider:build687
docker save dxspider-prod-dxspider:build687 | gzip > "$BACKUP/dxspider-image-build687.tar.gz"

ls -la "$BACKUP"
```

### 3a. Inspect the VPS backup before cutover (required)

Do **not** proceed to upload/build until this checklist passes. Record `$BACKUP` (the stamped path).

```bash
# Still on the VPS; BACKUP=... from above
echo "BACKUP=$BACKUP"
test -d "$BACKUP/connect" && test -f "$BACKUP/connect/sk0mmr" && test -f "$BACKUP/connect/sk1mmr" \
  && test -f "$BACKUP/connect/k1ttt" && test -f "$BACKUP/connect/da0bcc-7" \
  && test -f "$BACKUP/connect/w1nr" && test -f "$BACKUP/connect/sm7iun-1" \
  && echo "connect/ OK" || echo "CONNECT BACKUP INCOMPLETE"
test -f "$BACKUP/local/DXVars.pm" && test -f "$BACKUP/local/Listeners.pm" && echo "local/ OK" || echo "LOCAL BACKUP INCOMPLETE"
test -f "$BACKUP/local_cmd/crontab" && echo "local_cmd/ OK" || echo "LOCAL_CMD BACKUP INCOMPLETE"
test -s "$BACKUP/dxusers-backup.db" && echo "dxusers-backup.db OK ($(wc -c < "$BACKUP/dxusers-backup.db") bytes)" || echo "DXUSERS BACKUP MISSING"
test -d "$BACKUP/local_data" && echo "local_data/ OK" || echo "LOCAL_DATA BACKUP MISSING"
test -d "$BACKUP/filter" && test -d "$BACKUP/msg" && echo "filter+msg OK" || echo "FILTER/MSG EXPORT MISSING"
test -d "$BACKUP/scripts" && test -f "$BACKUP/scripts/n3gb" && echo "scripts/ OK" || echo "SCRIPTS EXPORT MISSING"
test -s "$BACKUP/dxspider-image-build687.tar.gz" && gzip -t "$BACKUP/dxspider-image-build687.tar.gz" \
  && echo "687 image tarball OK ($(du -h "$BACKUP/dxspider-image-build687.tar.gz" | awk '{print $1}'))" \
  || echo "687 IMAGE TARBALL BAD"
ls -la "$BACKUP/connect"
```

Keep `$BACKUP` until 940 is confirmed. Rollback uses this VPS tree + `docker load` of the 687 image (see §9). **No live rollback drill** on production — verifying the backup here (and the local image load in §2) is the prep; if cutover and rollback both fail, debug from these artifacts.

**Done 2026-12-05:** local §2 `docker load` of `backups/dxspider-image-build-687.tar` succeeded (image id `e08b6a159632`). VPS §3/§3a backup created and inspected: `/home/sysop/backups/dxspider-pre-940-20261205T2000Z` (connect×6, local, local_cmd, dxusers 75 599 872 bytes, filter/msg, 687 image gzip 165M `gzip -t` OK). Helper: `scripts/vps-pre940-backup.sh`. That copy stays as a known rollback image. It is not the cutover backup: run §3 again on cutover day (§3b).

---

## 3b. Cutover-day backup, passwords, and host changes

Do this list before `docker compose down`. The path / Linux firewall check for TCP 80 and 443 is one item. The rest are required too.

### Passwords

1. On this PC, edit `DXSpider\docker\entrypoint.sh` and replace `WEB_PASS='????????'` with the web-console password (§1b). That one value is ttyd on port 8080 and the container Unix password for `sysop`. Do not commit it. Do not upload the file while it still contains `????????`.
2. After 940 is up, and not before, set the DXSpider password for `W3LPL-9` to that same value (§6a, then §7c). Admin login needs that cluster password. The entrypoint does not set it.

### Fresh backup

Run **§3** and **§3a** again with a new timestamp before stopping the node. The 2026-12-05 tree remains. Contest traffic will have changed `dxusers` and spots since then. Do not cut over on the December 5 backup alone.

### What changes on the VPS host

| Host path or setting | Cutover action |
|---|---|
| `/home/sysop/dxspider-prod/Dockerfile` | Replace with `Dockerfile.940-deploy` after saving `Dockerfile.687.bak` (§4). |
| `/home/sysop/dxspider-prod/docker-compose.yml` | Replace with `docker-compose.940.yml`. Keeps 23, 7300, 7373, 3607, 8001, and 8080. Adds `127.0.0.1:17381:17381` for the Admin relay. Does not publish 7381. Adds bind mounts for `filter/`, `msg/`, and `scripts/`. |
| `/home/sysop/dxspider-prod/entrypoint.sh` | **New file on the host.** Build 687 has this script only inside the image. The 940 Dockerfile `COPY`s this host file. It starts loopback `sshd`, ttyd, the cluster, DXWeb Admin on `127.0.0.1:7381`, and the relay on `17381`. |
| `/home/sysop/dxspider-prod/local_cmd/crontab` | Replace with the merged crontab (save `crontab.687.bak`). Connect jobs stay. The new lines are the §1a example (bad lists, CTY.DAT, USDB). Change those times, and change the intervals if you want a different cadence. This file is on the host and is bind-mounted. |
| `/home/sysop/dxspider-prod/filter/` and `msg/` | **New host directories.** On 687 these lived only in the container layer. Copy them out of the running container into the §3 backup, then onto these host paths, before the container is removed (§4). |
| `/home/sysop/dxspider-prod/scripts/` | **New host directory.** Same export as `filter/` and `msg/`. This is the live `/spider/scripts` tree (stock templates and per-user scripts such as `n3gb`). The 940 container bind-mounts this directory. Do not replace the whole tree from the git image. After seeding from the backup, add packaged `build-940/scripts/startup` (§4). |
| Path / Linux firewall check (80 / 443) | Read-only checks below. Confirm how 80 and 443 behave on the host and from outside. Fix host filters only if those checks show a Linux-side block. Use hPanel only if that firewall is enabled. |
| `/etc/caddy/Caddyfile` and the `caddy` service | **New host service.** Install Debian Caddy, replace the stock site block with `docker/Caddyfile` after putting a real email in it, and enable the service. Caddy is not inside the container. |
| `docker.service` | Already enabled. Confirm it stays `enabled` after the new container is up (§6). Restart policy stays `unless-stopped`. |

### What you do not change on the host

- `connect/`, `local/`, and `local_data/` stay as they are on the VPS. The upgrade does not read `production-vps/connect/` from git, and it does not upload `spider/connect/` from this PC. `scripts/` is seeded by copying it out of the running container; then install packaged `build-940/scripts/startup` onto that host tree (§4). `Listeners.pm` does not gain a 7381 listener. DXWeb Admin is a separate process.
- `/etc/nftables.conf` — the `host_block` table drops listed sources. It is not the allow list for these ports. This host has no `ufw` and no `firewalld`.
- Host `sshd`, the `sysop` account, and `noip-duc`. Loopback `sshd` for the Admin Linux terminal is inside the container, started by `entrypoint.sh`.
- No host systemd unit for DXWeb Admin. Do not install `dxweb-admin.service` on the VPS. §6a starts `admin.pl` in the container. Caddy is the host service that faces the internet.

### Path / Linux firewall check (80 / 443)

Before installing Caddy, verify whether TCP **80** and **443** are free on the host and reachable from outside. Do not treat “port closed” as a Hostinger hPanel problem by default. Separate **nothing listening** from a **path or host filter**.

Ports Caddy and the cluster need once cutover is done:

| Port | Purpose |
|---|---|
| 22 | SSH |
| 23 | User telnet |
| 7300 | User telnet |
| 7373 | User telnet |
| 3607 | Incoming node (ARCluster / K3LR) onto container 8001 |
| 8001 | Node-to-node |
| 8080 | Existing ttyd web console. Stays plain HTTP |
| 80 | Let’s Encrypt issuance and renewal, and the redirect to HTTPS |
| 443 | Public DXWeb Admin. Caddy terminates TLS and proxies to `127.0.0.1:17381` |

Do not publish or open these to the internet:

| Port | Why it stays closed |
|---|---|
| 7380 | DXWeb public portal. It is not installed |
| 7381 | Admin’s own HTTP listener. It stays on container loopback |
| 17381 | Relay from Caddy to Admin. Docker publishes it on `127.0.0.1` only |

**Read-only checks (as `sysop`; use `sudo` only for the live ruleset dump):**

1. **Listeners.** `ss -tlnp` (or `ss -ltn`). Before Caddy is installed there should be **no** listener on `:80` or `:443`. Existing cluster ports (22, 23, 7300, 7373, 3607, 8001, 8080) should still be listening.
2. **Host firewall.** Dump the live rules if you can: `sudo nft list ruleset` and/or `sudo iptables -L -n` (and `iptables -t nat -L -n` if Docker is in play). Also read `/etc/nftables.conf`. On this VPS that file is only the `host_block` table (policy accept plus listed abusive-source drops). There is no `ufw` and no `firewalld`. Do not edit `/etc/nftables.conf` for this upgrade unless a check shows a host-side block of 80/443 and you have approved that change.
3. **On-box curl.** From the VPS: `curl -v --connect-timeout 5 http://127.0.0.1:80/` and the same against the public IPv4 (and `:443` with `curl -vk` for HTTPS). **Connection refused** in ~0 ms means the kernel sent RST — **nothing is listening**. That is expected before Caddy. A hang or timeout on loopback would point at a local filter, not “no listener.”
4. **External probe.** From a machine off the VPS (for example the operator Windows PC), open TCP 80 and 443 to `147.79.74.113`, and compare with a known-open port such as 22 or 8080.
   - **Fast refuse** with no listener on the host → path is open; only Caddy is missing.
   - **Timeout / filtered** while 22 or 8080 opens quickly → something on the path (provider edge, network ACL, or a live host filter) is dropping SYN for 80/443. That is not explained by “nothing listening” alone.
5. **IPv6.** If `w3lpl.net` has an AAAA, repeat the external check on that address. A closed IPv6 path with a published AAAA makes Let’s Encrypt issuance fail.

`w3lpl.net` must resolve to this VPS before Caddy asks Let’s Encrypt for a certificate. Leave 80 and 443 usable after cutover. Renewal uses port 80.

#### Hostinger hPanel firewall (only if enabled)

hPanel is Hostinger’s website control panel for this VPS (`srv1849451`, `147.79.74.113`). If a **firewall is enabled** there, it sits in front of the VM and SSH cannot see those rules. In that case, allow TCP **80** and **443** (and the same for any published AAAA), leave 22, 23, 7300, 7373, 3607, 8001, and 8080 allowed, and do **not** allow **7380**, **7381**, or **17381**.

If the hPanel firewall was **never created / is not enabled**, do not invent an hPanel allow step. Rely on the Linux and external checks above. If those checks show an external timeout on 80/443 while other ports work, investigate Hostinger network / edge filtering (or the live host ruleset) — not a missing hPanel allow list that does not exist.

### Caddy on the VPS host

Caddy is a host service. It is not a process in the `dxspider` container, and it is not `dxweb-admin.service`.

**sudo:** `sysop` on this VPS does not have passwordless sudo. `apt-get install caddy`, writing `/etc/caddy/Caddyfile`, and `systemctl enable/restart caddy` need a root shell or an interactive sudo password. Plan for the operator to run those host steps as root if agent SSH as `sysop` cannot elevate.

Confirm nothing is already listening on 80 or 443, then install Caddy and enable it:

```bash
ss -ltn | egrep ':80 |:443 ' || echo "80 and 443 are free"
sudo apt-get update && sudo apt-get install -y caddy
sudo systemctl enable --now caddy
```

**ACME email:** On this PC, edit `DXSpider\docker\Caddyfile` (or the copy under `build-940/`) and replace `replace-me@example.com` with a real contact email in the global block (`email …`). That address is what Let’s Encrypt stores for expiry notices. Do **not** commit the filled-in email if you want it kept out of git. Upload the file to `/home/sysop/dxspider-prod/Caddyfile`, then install it (needs sudo):

```bash
sudo cp /home/sysop/dxspider-prod/Caddyfile /etc/caddy/Caddyfile
sudo systemctl restart caddy
```

The site block proxies `w3lpl.net` to `127.0.0.1:17381` and sends `X-Real-IP`. Caddy sets `X-Forwarded-Proto`. Admin accepts that header only when the TCP peer is `127.0.0.1`, which is why the container relay exists and why `DXWEB_SCHEME` stays `http`. Setting `DXWEB_SCHEME=https` makes `admin.pl` speak TLS itself and exit unless `DXWEB_TLS_CERT` and `DXWEB_TLS_KEY` are set. Do not set that. Caddy is the only TLS endpoint.

Caddy can obtain the certificate as soon as port 80 is reachable from the internet (see the path / Linux check above) and `w3lpl.net` points here. Until `admin.pl` and the relay are up, `https://w3lpl.net/` returns a gateway error. That is expected. Recheck it in §6a.

---

## 4. Copy new files from this PC to the VPS

From **Windows** (PowerShell), project root `C:\Users\mbdev\OneDrive\Desktop\DXSpider`:

```powershell
$key = ".\Archive\Hostinger"
$vps = "sysop@147.79.74.113"   # do not use $host — reserved/automatic in PowerShell
$dst = "${vps}:/home/sysop/dxspider-prod"

# Preserve current remote recipe under a dated name first (on VPS), then upload:
ssh -i $key $vps "cd /home/sysop/dxspider-prod && cp -a Dockerfile Dockerfile.687.bak && cp -a docker-compose.yml docker-compose.yml.687.bak && cp -a local_cmd/crontab local_cmd/crontab.687.bak"

# Upload ONLY the new recipe files + merged crontab. Do NOT scp connect/, local/, or local_data/.
scp -i $key .\docker\Dockerfile.940-deploy ${dst}/Dockerfile.940-deploy
scp -i $key .\docker\docker-compose.940.yml ${dst}/docker-compose.940.yml
scp -i $key .\docker\entrypoint.sh ${dst}/entrypoint.sh
scp -i $key .\spider\local_cmd\crontab ${dst}/local_cmd/crontab
scp -i $key .\docker\Caddyfile ${dst}/Caddyfile
```

**Do not upload / overwrite on the VPS:** `connect/`, `local/`, `local_data/`, or the whole `scripts/` tree (except what cron later writes for `bad*`). Those directories are the live production node. `scripts/` is copied out of the running container during the backup, then bind-mounted. The one intentional scripts addition from this package is `scripts/startup` (§4).

**Entrypoint today (687):** there is **no** `entrypoint.sh` on the VPS host project dir — it is baked into the image as `/entrypoint.sh` (`USER sysop`). The 940 deploy **adds** a host `entrypoint.sh` so `Dockerfile.940-deploy` can `COPY` it (ttyd + DXWeb Admin + loopback sshd; image runs as root then drops to sysop).

**Critical:** upload `DXSpider\docker\entrypoint.sh` (production) only after §1b. `WEB_PASS` must be the real web-console password, not `????????`. That file starts DXWeb Admin on `127.0.0.1:7381` and the relay on `17381`, and `Dockerfile.940-deploy` `COPY`s it. Do not upload a sandbox entrypoint in its place. Do not commit the filled-in password. After upload, install the Caddyfile (only after its email placeholder is replaced):

```bash
sudo cp /home/sysop/dxspider-prod/Caddyfile /etc/caddy/Caddyfile
sudo systemctl restart caddy
```

Seed `filter` and `msg` host directories from the backup you just made on the VPS (preferred — freshest):

```bash
# on VPS
cd /home/sysop/dxspider-prod
cp -a /home/sysop/backups/dxspider-pre-940-*/filter .
cp -a /home/sysop/backups/dxspider-pre-940-*/msg .
# If multiple backups exist, pick the STAMP directory explicitly.
chown -R sysop:sysop filter msg
```

Or copy from the Windows capture (`spider\filter`, `spider\msg`) if you trust that snapshot more than the live export.

Seed `scripts` the same way. This directory is the live node scripts tree. Do not replace the whole tree with a blind copy from the 940 image.

```bash
cd /home/sysop/dxspider-prod
cp -a /home/sysop/backups/dxspider-pre-940-*/scripts .
# If multiple backups exist, pick the STAMP directory explicitly.
chown -R sysop:sysop scripts
```

Checked on the running node on 2026-12-15: `/spider/scripts/startup` does not exist. `scripts/` holds the stock templates plus `n3gb`, whose only line is `sh/wwv/1`. None of the four expressions below appear in `local/`, `local_cmd/`, `scripts/`, `connect/`, or the 2026-12-05 backup. The December 5 backup did not include `scripts/`; the cutover-day backup does.

After that backup is safely stored, edit the host copy `scripts/startup` if the file exists. Remove every line that begins with one of these, whatever value is assigned:

```text
set/var $main::maxconnect_user
set/var $main::localhost_alias_ipv4
set/var $main::localhost_alias_ipv6
set/var @main::localhost_names
```

Leave every other line. On this node the removal has nothing to delete. The backup keeps the unmodified export.

**Order before recreate:** while 687 is still running (or from the stamped cutover `$BACKUP`), seed host bind-mount trees **before** `docker compose down` / build:

1. `cp -a $BACKUP/filter` and `msg` into `/home/sysop/dxspider-prod/`
2. `cp -a $BACKUP/scripts` into `/home/sysop/dxspider-prod/` (preserves `n3gb` and stock templates)
3. Then install packaged `scripts/startup` onto that host tree (next)

Do not wait until after the 940 container exists to create `filter/`, `msg/`, and `scripts/` on the host — compose will mount empty dirs if they are missing.

Then install the packaged node startup script from this repository. DXSpider runs `/spider/scripts/startup` automatically after cluster init and before connections (every `cluster.pl` start). The bind mount makes the host file that path.

```bash
# From the operator PC (or copy build-940/scripts/startup onto the VPS another way):
# Install into the host scripts tree that compose mounts as /spider/scripts
cp /path/to/DXSpider-Docker/build-940/scripts/startup /home/sysop/dxspider-prod/scripts/startup
chown sysop:sysop /home/sysop/dxspider-prod/scripts/startup
```

**LF only:** `scripts/startup` must use Unix newlines (LF). A Windows CRLF copy makes DXSpider store values with a trailing CR (debug shows `'5%0D'`). The repository locks this with `.gitattributes` (`build-940/scripts/startup text eol=lf`). After any scp/edit from Windows, confirm no CR: `python3 -c "print(open('scripts/startup','rb').read().count(bytes([13])))"` should print `0`.

Packaged contents (`build-940/scripts/startup`):

```text
set/var $DXUser::maxconnlist = 5
set/var $main::tmlinterval = 30
set/var $main::tmladd = 15
set/var $main::tmlmaxdelay = 120
```

If a pre-existing `scripts/startup` already has other keepable lines after the cleanup above, append these four `set/var` lines instead of overwriting the whole file. On this node there is no prior `startup`, so installing the packaged file as-is is correct. Do not put these lines in `local_cmd/crontab`, MotD, or `entrypoint.sh`.

Install the new compose/Dockerfile as the active names **after** stop (next section), or switch now:

```bash
cd /home/sysop/dxspider-prod
cp -a Dockerfile.940-deploy Dockerfile
cp -a docker-compose.940.yml docker-compose.yml
# entrypoint.sh already in place for COPY during build
```

---

## 5. Stop the container

```bash
cd /home/sysop/dxspider-prod
docker compose down
# Confirm nothing is bound to the service ports (should be empty of dxspider):
docker ps -a --filter name=dxspider
ss -ltn | egrep ':23 |:7300 |:7373 |:3607 |:8001 |:8080 |:7381 |:17381 ' || true
```

Remove stale lock if present:

```bash
rm -f local_data/cluster.lck
```

**`bad*` note (new files):** Before first 940 start, if `local_data/badspotter` (and sibling `bad*`) are missing, the node may migrate the image’s `initial_data` copies. That seed is the **official download** set — it does **not** replace `connect/` or other config. Verify after start:

```bash
ls local_data/bad* 2>/dev/null | head
grep -n W3LPL local_data/badspotter || echo "no W3LPL in local_data/badspotter"
ls connect/   # still the production partner scripts
```

If W3LPL appears in badspotter, remove that entry and restart before relying on sysop login `W3LPL-9`.

---

## 6. Rebuild and start

```bash
cd /home/sysop/dxspider-prod
# Ensure active filenames point at the 940 recipe
test -f Dockerfile && test -f docker-compose.yml && test -x entrypoint.sh

docker compose build --pull --no-cache
docker compose up -d
docker compose ps
```

Expect `RestartPolicy=unless-stopped` and status `running`.

Confirm Docker still enabled for reboot:

```bash
systemctl is-enabled docker    # must be: enabled
systemctl is-active docker     # must be: active
docker inspect dxspider --format 'RestartPolicy={{.HostConfig.RestartPolicy.Name}}'
```

If `docker` were ever disabled: `sudo systemctl enable --now docker` (needs sudo).

### 6a. Start DXWeb Admin

DXWeb Admin is not a host service. `entrypoint.sh` starts it inside the container after internal cluster port **27754** is up: `perl /spider/dxweb-admin/admin.pl` listening on **127.0.0.1:7381**, then the relay on **17381**. Do not install `dxweb-admin.service` on the VPS. Do not publish port **7380** or **7381**.

After `docker compose up -d`, confirm the process from inside the container. The host has no listener on 7381, so a host `curl` to port 7381 fails even when Admin is healthy.

```bash
docker logs dxspider 2>&1 | grep -E 'Port 27754 up|Starting DXWeb Admin|loopback relay|Listening at'
docker exec dxspider sh -c 'ps -ef | grep "[a]dmin.pl" || echo "admin.pl NOT RUNNING"'
docker exec dxspider curl -sS -o /dev/null -w '%{http_code}\n' http://127.0.0.1:7381/
curl -fsS -o /dev/null -w '%{http_code}\n' https://w3lpl.net/
```

Expect HTTP **200** from both curls. `http://w3lpl.net/` should redirect to `https://w3lpl.net/`. If `admin.pl` is not running, wait until 27754 is up, then start one copy. Leave `DXWEB_SCHEME=http` and `DXWEB_HOST=127.0.0.1`.

```bash
docker exec dxspider sh -c '(echo >/dev/tcp/127.0.0.1/27754) && echo 27754 up || echo 27754 DOWN'
docker exec -d -u sysop -w /spider/dxweb-admin \
  -e DXSPIDER_ROOT=/spider \
  -e DXS_HOST=127.0.0.1 \
  -e DXS_PORT=27754 \
  -e DXWEB_HOST=127.0.0.1 \
  -e DXWEB_PORT=7381 \
  -e DXWEB_CLIENT_PORT=7380 \
  -e DXWEB_CLIENT_SCHEME=http \
  -e DXWEB_CLIENT_HOST=127.0.0.1 \
  -e DXWEB_SCHEME=http \
  -e MOJO_REVERSE_PROXY=0 \
  dxspider perl /spider/dxweb-admin/admin.pl
docker exec dxspider curl -sS -o /dev/null -w '%{http_code}\n' http://127.0.0.1:7381/
```

If the relay is missing, the entrypoint starts it once 7381 answers. A container restart does that. Do not publish 7381 to make the host curl work.

Then set the `W3LPL-9` DXSpider password (§7c) and log in at `https://w3lpl.net/` with that password. Confirm the console connects, not only that the page returns 200. The Unix `sysop` password for the Admin Linux terminal is the `WEB_PASS` you put in `entrypoint.sh` before the build.

---

## 7. Post-start verification

### 7a. Post-start checklist (do these after `compose up -d`)

- [ ] **Build 940** — OS Debian 13; `git` short hash `83bb1495`; banner / telnet shows build 940  
- [ ] **Ports** — container listeners 7300, 8001, 8080, and **127.0.0.1:7381**; host publishes 23 / 7300 / 7373 / 3607 / 8001 / 8080 and **127.0.0.1:17381**. Host 80 and 443 belong to Caddy. Host 7381 is closed  
- [ ] **`connect/` preserved** — all six peer scripts still present; crontab still has the production `connect …` lines  
- [ ] **`bad*` present** — `local_data/bad*` (or image seed); **no** `W3LPL` in `badspotter`  
- [ ] **`scripts/startup`** — host file present; `docker exec dxspider test -f /spider/scripts/startup`; four packaged `set/var` lines auto-ran at cluster start  
- [ ] **Partner links** — `sk0mmr` / `sk1mmr` / `k1ttt` / `da0bcc-7` / `w1nr` / `sm7iun-1` reconnect  
- [ ] **ttyd** — `http://w3lpl.net:8080` returns 401 without credentials; HTTP Basic `sysop` + `WEB_PASS` works (private window if prompt missing)  
- [ ] **DXWeb Admin UI** — inside the container, `http://127.0.0.1:7381/` returns 200. In a browser, `https://w3lpl.net/` returns 200 and the console connects  
- [ ] **After 940 is up (not before):** set/confirm `W3LPL-9` DXSpider password = web-console password so DXWeb Admin can log in (priv 9 alone isn’t enough). Sandbox already has this; production may not.  
- [ ] **Admin login** — browser: callsign `W3LPL-9`, password = ttyd web-console password  
- [ ] **Admin Linux terminal** — SSH to `localhost` as Unix `sysop` with the same web-console password (loopback sshd)  
- [ ] **Admin Registration** — left-menu Registration may show `ERROR: registration_unavailable` with stock defaults; **expected** (see §7d). Do not enable `$reg_enable` for cutover  
- [ ] **usdb** — `usdb.v1` present; `usdb.db` may appear under 940 (expected)  
- [ ] **Restart policy** — `unless-stopped`; `docker.service` enabled  

### 7b. Commands (copy/paste)

```bash
# Image / OS / commit
docker exec dxspider sh -c 'head -1 /etc/os-release; git -C /spider rev-parse --short HEAD; git -C /spider remote get-url origin'

# Banner / version (from logs or telnet)
docker logs dxspider 2>&1 | grep -m1 'DXSpider v'
# From your PC: telnet w3lpl.net 7300  (or 23 / 7373) — expect "build 940"

# Listeners inside container
docker exec dxspider sh -c 'for p in 7300 8001 8080 7381; do (echo >/dev/tcp/127.0.0.1/$p) 2>/dev/null && echo port $p up || echo port $p DOWN; done'
docker logs dxspider 2>&1 | grep -E 'DXWeb Admin|Listening at.*7381|ttyd|Loopback sshd' | tail -15

# Host publishes. 17381 must be 127.0.0.1 only. 7381 must be absent. 80 and 443 are Caddy.
ss -ltn | egrep ':23 |:7300 |:7373 |:3607 |:8001 |:8080 |:7381 |:17381 |:80 |:443 '

# Crontab + preserved connect scripts
docker exec dxspider wc -l /spider/local_cmd/crontab
grep -E 'connect |bad' /home/sysop/dxspider-prod/local_cmd/crontab
ls /home/sysop/dxspider-prod/connect

# Badspotter / warning markers from image
docker exec dxspider sh -c 'ls /spider/initial_data/BADSPOTTER_* 2>/dev/null; ls /spider/local_data/bad* 2>/dev/null | head; grep -c W3LPL /spider/local_data/badspotter || true'

# usdb migration (940)
docker exec dxspider sh -c 'ls -la /spider/local_data/usdb.v1 /spider/local_data/usdb.db 2>/dev/null'

# DXWeb Admin inside the container, then the public HTTPS site
docker exec dxspider curl -sS -o /dev/null -w 'admin=%{http_code}\n' http://127.0.0.1:7381/
curl -fsS -o /dev/null -w 'https=%{http_code}\n' https://w3lpl.net/
```

Sysop console path: login **`W3LPL-9`** (not bare `W3LPL` — own-call hang).

### 7c. After 940 is up — access map and W3LPL-9 DXSpider password

**How to connect (do not confuse these):**

| Surface | URL / port | Auth |
|---|---|---|
| DXWeb Admin (dashboard) | `https://w3lpl.net/` | Callsign **`W3LPL-9`**, password = **`WEB_PASS`** (cluster password from step 4 below) |
| ttyd web console | `http://w3lpl.net:8080` | Browser **HTTP Basic**: user **`sysop`**, password = **`WEB_PASS`**. After Basic succeeds, `console.pl` is already **`W3LPL-9`** (no second HTML form). If the browser shows no prompt, try a private window — Basic credentials are often cached. |
| Telnet | `w3lpl.net` **23 / 7300 / 7373** | Callsign login as usual |

Partner **SSID / connect-script** identity (for example the callsign string in `connect/k1ttt`) is **not** the Admin UI login. Changing a partner SSID is editing `connect/` + disc/reconnect. Admin login is always **`W3LPL-9`** + the cluster password set below.

**Set the cluster password (same cutover pass as first Admin login):**

1. Only after the 940 container is up and §6a shows `admin.pl` answering. The entrypoint sets ttyd Basic Auth and the Unix password from `WEB_PASS`. It does **not** write the DXSpider password for `W3LPL-9`.
2. Open `http://w3lpl.net:8080`. Complete HTTP Basic as `sysop` / `WEB_PASS`. That session is `console.pl` as `W3LPL-9` inside the container, so cluster commands are local.
3. Do **not** type bare `W3LPL` on telnet/console for this node’s own call — use **`W3LPL-9`** (SSID). Bare `W3LPL` hangs.
4. `set/password W3LPL-9 <the WEB_PASS string>`
5. Open `https://w3lpl.net/` and log in as `W3LPL-9` with that same string. Admin needs privilege 9 or higher and a cluster password. `W3LPL-9` is already privilege 9.
6. Telnet on 23, 7300, or 7373 refuses `set/password`. Use the ttyd console on 8080 (or a local `console.pl` session).

Do not write the real password into this runbook. The string in step 4 is the value you assigned to `WEB_PASS` in `entrypoint.sh` (§1b).

Partner links should reconnect from the **preserved** `connect/` scripts via the retained crontab lines. Confirm `ls /home/sysop/dxspider-prod/connect` still lists those six files.

The example schedule is in §1a. Change the times, and change the intervals if you want a different cadence. Upstream asks for a bad-list download minute between 15 and 40, other than the sample minute 24, with one download per minute. To force the bad lists once after upgrade (optional):

```text
# in DXSpider console as sysop:
download http://dxspider.dxcluster.net/download/bad*
load/badspotter
load/badnode
load/baddx
load/badwords
load/badip
```

### 7d. Admin Registration menu shows `registration_unavailable` (expected)

After Admin login, the left-menu **Registration** page may show **`ERROR: registration_unavailable`**. That is **normal** on a stock 940 cutover. It is not a Caddy, ttyd, password, or firewall fault.

Build 940 ships the Admin Registration UI, but the DXReg subsystem stays off until `$main::reg_enable` is turned on. Packaged defaults leave it off (`$reg_enable = 0` in `DXVars.pm.issue`; production `/spider/local/DXVars.pm` does not enable it; packaged `scripts/startup` does not set it). Admin handlers require `$main::reg_enable && DXReg::ready()`; both are false, so the UI returns `registration_unavailable`.

This is **not** the same gate as classic `$main::reqreg` (cluster default `0` = registration not required for logins). The Admin error means the **new Registration subsystem is off**. Classic `reqreg` alone does not open the Admin Registration panel.

**Do not enable Registration as part of the 940 cutover.** Leave `$reg_enable` off unless you later decide you want the DXReg workflow.

> **Footnote — enable later only if you choose:** Durable enable is `$reg_enable = 1` in `/spider/local/DXVars.pm` (loaded before `DXReg::init`), then a cluster restart so `DXReg::init` runs. Putting `set/var $main::reg_enable = 1` only in `scripts/startup` is too late: `DXReg::init` runs **before** that script. When registration is enabled, `DXReg::init` **forces** `$reqreg = 1` and `$passwdreq = 0`. While disabled, DXReg does not change traditional `reqreg` / `passwdreq`. Optional email/Telegram knobs in `DXVars.pm.issue` stay off unless you configure them separately.

---

## 8. Reboot smoke test (recommended once)

Only after 940 looks healthy:

```bash
sudo reboot
```

After the host returns:

```bash
systemctl is-active docker
docker ps --filter name=dxspider
docker inspect dxspider --format 'RestartPolicy={{.HostConfig.RestartPolicy.Name}} Status={{.State.Status}}'
# telnet again — build 940
```

If the container is missing or `exited`, check `docker compose -f /home/sysop/dxspider-prod/docker-compose.yml ps` and `docker logs dxspider`. A prior manual `docker stop` without `compose up -d` can leave `unless-stopped` inactive until an explicit start; always bring the stack up with `docker compose up -d` after maintenance.

---

## 9. Rollback to build 687

Use only if 940 must be abandoned. **Do not** schedule a live rollback drill “just to practice.”

**Authoritative backup (created §3 / §3a, verified 2026-12-05):**

```bash
BACKUP=/home/sysop/backups/dxspider-pre-940-20261205T2000Z
```

If you created a newer stamped backup at cutover, use that path instead. Confirm it still passes the §3a checks before proceeding.

### 9a. Stop 940

```bash
cd /home/sysop/dxspider-prod
docker compose down
docker ps -a --filter name=dxspider
rm -f local_data/cluster.lck
```

### 9b. Restore recipe files (687 compose / Dockerfile / crontab / entrypoint)

Prefer `*.687.bak` from the §4 upload step if present; otherwise restore from `$BACKUP`:

```bash
# Recipe — bak files (created during §4) or backup tree
if [ -f Dockerfile.687.bak ]; then cp -a Dockerfile.687.bak Dockerfile
else cp -a "$BACKUP/Dockerfile" Dockerfile; fi

if [ -f docker-compose.yml.687.bak ]; then cp -a docker-compose.yml.687.bak docker-compose.yml
else cp -a "$BACKUP/docker-compose.yml" docker-compose.yml; fi

if [ -f local_cmd/crontab.687.bak ]; then cp -a local_cmd/crontab.687.bak local_cmd/crontab
else cp -a "$BACKUP/local_cmd/crontab" local_cmd/crontab; fi

# Host entrypoint.sh: live 687 has none (baked into the image). The §3 backup usually
# has none either. After docker load of build687, use the image's /entrypoint.sh —
# do not leave a 940 host entrypoint.sh in place if compose/build would COPY it again.
rm -f entrypoint.sh
```

The restored **687** compose typically has **no** `7381` publish and may **not** mount `filter/` / `msg/` (those lived in the container layer on 687). That is expected. Loading `dxspider-prod-dxspider:build687` restores the pre-upgrade `/entrypoint.sh` inside the image.

### 9c. Restore production config from `$BACKUP` (if 940 damaged it)

Only if `connect/`, `local/`, or `local_cmd/` were changed or corrupted during the 940 attempt:

```bash
cp -a "$BACKUP/connect/." connect/
cp -a "$BACKUP/local/." local/
cp -a "$BACKUP/local_cmd/." local_cmd/
ls connect/   # expect: da0bcc-7 k1ttt sk0mmr sk1mmr sm7iun-1 w1nr
```

**Optional — rewind node state** (overwrites post-upgrade DB / files; skip unless needed):

```bash
tar -C "$BACKUP/local_data" -cf - . | tar -C local_data -xf -
cp -a "$BACKUP/dxusers-backup.db" local_data/dxusers.db
rm -f local_data/cluster.lck local_data/dxusers.db-journal
```

**Optional — put filter/msg back into host dirs** (useful if you keep 940-style mounts, or to re-`docker cp` into a 687 container later):

```bash
cp -a "$BACKUP/filter/." filter/ 2>/dev/null || mkdir -p filter && cp -a "$BACKUP/filter/." filter/
cp -a "$BACKUP/msg/." msg/ 2>/dev/null || mkdir -p msg && cp -a "$BACKUP/msg/." msg/
```

On pure 687 compose (no filter/msg binds), after the container is up you can restore into the writable layer:

```bash
# only after 687 container is running — see 9e
# docker cp "$BACKUP/filter/." dxspider:/spider/filter/
# docker cp "$BACKUP/msg/." dxspider:/spider/msg/
```

### 9d. Load the saved 687 image (prefer this over rebuilding)

```bash
test -s "$BACKUP/dxspider-image-build687.tar.gz"
gzip -t "$BACKUP/dxspider-image-build687.tar.gz"
gunzip -c "$BACKUP/dxspider-image-build687.tar.gz" | docker load
# Expect: dxspider-prod-dxspider:build687 (same id as pre-upgrade, e.g. e08b6a159632)
docker tag dxspider-prod-dxspider:build687 dxspider-prod-dxspider:latest
docker images dxspider-prod-dxspider
```

Start **without rebuilding** so Compose does not compile a new image from the restored Dockerfile:

```bash
docker compose up -d --no-build
docker compose ps
docker inspect dxspider --format 'Image={{.Config.Image}} ID={{.Image}} RestartPolicy={{.HostConfig.RestartPolicy.Name}} Status={{.State.Status}}'
```

If `--no-build` still tries to build (older compose / missing image name), either fix the tag as above or temporarily set the service to `image: dxspider-prod-dxspider:build687` in `docker-compose.yml`, then `up -d --no-build`.

**Avoid** `docker compose build` during rollback unless the saved tarball is unusable — a rebuild needs network and may not match the exact pre-upgrade image.

### 9e. If 687 compose has no filter/msg mounts

Re-copy from `$BACKUP` into the running container (687 stored these in the container layer):

```bash
docker cp "$BACKUP/filter/." dxspider:/spider/filter/
docker cp "$BACKUP/msg/." dxspider:/spider/msg/
```

### 9f. Post-rollback verification checklist

- [ ] Container **Up**, `RestartPolicy=unless-stopped`  
- [ ] Image is the loaded **687** (`build687` / known id), not a fresh 940 build  
- [ ] Telnet / banner shows **build 687** (not 940)  
- [ ] Host ports: 23 / 7300 / 7373 / 3607 / 8001 / 8080 (687 map — **7381** may be absent; that is OK)  
- [ ] `connect/` still has all six peer scripts; crontab has connect jobs (no requirement for bad* jobs on 687)  
- [ ] Partners reconnect (`sk0mmr` / `sk1mmr` / `k1ttt` / `da0bcc-7` / `w1nr` / `sm7iun-1`)  
- [ ] ttyd web console on 8080 works  
- [ ] Sysop login **`W3LPL-9`** (not bare `W3LPL`)  
- [ ] `usdb.v1` present; ignore `usdb.db` if 940 created it (687 uses `usdb.v1`)  

```bash
docker logs dxspider 2>&1 | grep -m1 'DXSpider v'
docker exec dxspider sh -c 'for p in 7300 8001 8080; do (echo >/dev/tcp/127.0.0.1/$p) 2>/dev/null && echo port $p up || echo port $p DOWN; done'
ss -ltn | egrep ':23 |:7300 |:7373 |:3607 |:8001 |:8080 '
ls /home/sysop/dxspider-prod/connect
```

### 9g. If rollback itself fails

Stop. Diff live trees against `$BACKUP` before deleting anything. Do **not** wipe `connect/` or `local/` blindly. Debug with `docker logs dxspider`, `docker compose ps`, and the §3a backup listing. The local PC tarball (`backups/dxspider-image-build-687.tar`) is integrity-only for this workstation; the **authoritative** VPS rollback image remains `$BACKUP/dxspider-image-build687.tar.gz`.

---

## 10. Differences from the local sandbox (do not carry these to VPS)

The local sandbox **does** prove the image recipe (Debian 13, scm pin, official bad lists, build 940). It does **not** mirror production networking or ports.

| | Local sandbox (verified §0a) | Production VPS target |
|---|---|---|
| Image tag | `dxsandbox/dxspider:940-trixie` | Built as `dxspider-prod-dxspider` from `Dockerfile.940-deploy` |
| Container OS | Debian 13 / Perl 5.40.1 | Same (trixie) after upgrade |
| DXSpider | build 940 / `83bb1495` from scm | Same pin |
| Network | `internal: true` + socat gates; no internet | Public bridge; real internet required |
| Host ports | `127.0.0.1` gates for 23, 7300, 7373, 3607, 8001, 8080. Caddy on `127.0.0.1:443` for `https://dxadmin.localhost/` with a local CA. 7381 is not published | 23, 7300, 7373, 3607, 8001, 8080 on all interfaces. `127.0.0.1:17381` only. Host Caddy on 80 and 443 for `https://w3lpl.net/` |
| Data | Docker named volumes | Bind mounts under `~/dxspider-prod` |
| Restart | `restart: "no"` | `unless-stopped` + `docker.service` enabled |
| Entrypoint / ttyd / Admin | Admin on `127.0.0.1:7381` plus the relay. `WEB_PASS` is `????????` until you edit it. Caddy here uses a local certificate | Deploy production `entrypoint.sh` after §1b and host Caddy with Let’s Encrypt (§3b) |
| example.com | Local stub | Real DNS / outbound HTTP |
| Bad-list cron download | Present in crontab but **fails offline** (by design) | Must succeed on VPS |
| `connect/` + node config | Sandbox-only volumes | **Preserve** VPS `connect/`, `local/`, `local_data/`; only **`bad*`** is new |

---

## 11. Checklist summary

- [ ] **§1b / §3b:** `WEB_PASS='????????'` in the production `entrypoint.sh` is replaced with the real web-console password before upload. The real password is not committed.
- [ ] **§2:** `docker load` local `backups/dxspider-image-build-687.tar` succeeds (integrity only)  
- [ ] **§3b:** New cutover-day VPS backup passes §3a. The 2026-12-05 backup is kept and is not used as the only rollback copy.
- [ ] **§3b host changes:** Dockerfile, compose, new host `entrypoint.sh`, merged crontab, host `filter/` + `msg/` + `scripts/` (including packaged `scripts/startup`), and host Caddy are in place. Path / Linux firewall check for 80/443 done (listeners, nft/iptables, on-box refuse vs external timeout, compare other open ports). hPanel firewall touched only if that panel firewall is enabled. `/etc/nftables.conf`, `connect/`, `local/`, and `local_data/` were not edited for this upgrade.  
- [ ] Upload **only** `Dockerfile.940-deploy`, `docker-compose.940.yml`, production `entrypoint.sh`, `Caddyfile`, merged `crontab`, and packaged `scripts/startup` — **not** `connect/` / `local/` / `local_data/` or a blind full `scripts/` tree  

- [ ] Confirm VPS `connect/` and `local/` unchanged after upload. The upgrade did not read `production-vps/connect/` from git  
- [ ] Populate host `filter/`, `msg/`, and `scripts/` from the cutover-day VPS backup (preserve existing). If `scripts/startup` exists, remove the four `set/var` lines named in §4 and leave the rest. Then install packaged `build-940/scripts/startup` (or append its four `set/var` lines). Confirm host `scripts/startup` is present before `up -d` so `/spider/scripts/startup` auto-runs at every cluster start.
- [ ] `docker compose down`; clear `cluster.lck`  
- [ ] Activate 940 Dockerfile/compose names  
- [ ] `docker compose build --pull --no-cache` && `up -d`  
- [ ] Confirm `docker` enabled + `RestartPolicy=unless-stopped`  
- [ ] **§6a:** `admin.pl` is running in the container, `http://127.0.0.1:7381/` inside the container returns 200, and `https://w3lpl.net/` returns 200. Start Admin with the §6a command if the entrypoint did not.  
- [ ] **§7a post-start checklist** (build 940, ports, connect×6, bad*, partners, ttyd, Admin UI)  
- [ ] **After 940 is up (not before):** set/confirm `W3LPL-9` DXSpider password = web-console password so DXWeb Admin can log in (priv 9 alone isn’t enough). Sandbox already has this; production may not.  
- [ ] Confirm DXWeb Admin login as `W3LPL-9` with that password; Linux terminal as Unix `sysop`  
- [ ] Admin Registration `registration_unavailable` is expected with `$reg_enable` off (§7d) — not a cutover defect; do not enable for cutover  
- [ ] Optional reboot test (§8)  
- [ ] Keep VPS `$BACKUP` until satisfied — **no** live rollback drill; use **§9** (full procedure) only if abandoning 940  

Detail for the password step: see **§7c**. Registration UI error: **§7d**. Rollback detail: **§9a–§9g**.

---

*End of runbook.*
