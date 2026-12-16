# DXSpider on Hostinger VPS: current runbook

In this repository `WEB_PASS` and the build 687 ttyd string are the placeholder `????????`. Replace them before a build (DEPLOY §1b). Do not commit the real password.

Snapshot taken 2026-12-02 (UTC) by read-only SSH as `sysop`. Running version: **DXSpider V1.57 build 687**, git commit `9b55f03ff870d50a9d3e57090dc7408035a4a2b1` (branch `mojo`, `git describe` = `1.57-687-g9b55f03f`).

**Upgrade to build 940:** use [`DEPLOY_BUILD940_VPS.md`](DEPLOY_BUILD940_VPS.md). That cutover **keeps** production `connect/`, `local/`, and `local_data/` configuration; the **new** pieces are the 940 image, DXWeb Admin / openssh, the example crontab in DEPLOY §1a (bad lists, CTY.DAT, and USDB), and packaged `build-940/scripts/startup` (four `set/var` lines; DXSpider auto-runs `/spider/scripts/startup` at every cluster start — install per DEPLOY §4). Crontab times are an example. Change them. A sysop can also change the intervals. Keplerian elements and `set/external_ip` are left out. Do not replace `connect/` from the image or from a blind `scp -r`.

**Before cutover:** (1) on this PC, `docker load` `backups/dxspider-image-build-687.tar` (or `scripts/verify-local-687-image.ps1`) for integrity; (2) on the VPS, run DEPLOY §3a and confirm the stamped pre-940 backup (including `connect/` and the gzipped 687 image) before building 940. No live rollback drill — if upgrade and rollback both fail, debug from those artifacts.

**After 940 is up:** follow DEPLOY §7 / §7a post-start checklist. **Access:** Admin UI `https://w3lpl.net/` as `W3LPL-9`; ttyd `http://w3lpl.net:8080` with HTTP Basic `sysop` + `WEB_PASS` (cached Basic creds can hide the prompt). **After 940 is up (not before):** `set/password W3LPL-9` to the same `WEB_PASS` string so Admin login works (priv 9 alone isn’t enough). Partner SSID strings in `connect/` are not the Admin login. See DEPLOY §7c. Admin left-menu **Registration** showing `registration_unavailable` is expected (`$reg_enable` off by default; see DEPLOY §7d) — not a cutover defect; do not enable for cutover. Seed host `filter/` / `msg/` / `scripts/` from the stamped cutover backup before recreate; keep `scripts/startup` LF-only.

**Rollback to 687:** DEPLOY §9 (stop 940, restore recipe from `*.687.bak` or `$BACKUP`, optional config/state restore, `docker load` + `up --no-build`, post-rollback checks). Authoritative backup path from 2026-12-05: `/home/sysop/backups/dxspider-pre-940-20261205T2000Z`.

Secrets are not in this file. `entrypoint.sh` in this repository has `WEB_PASS='????????'`, not the live web-console password. Replace that placeholder before a build (DEPLOY §1b) and do not commit the real password. The Hostinger private key and the No-IP account file are not in this repository. On the operator PC they are `DXSpider\Archive\Hostinger` and `DXSpider\Archive\noip-duc.env.txt` (`NOIP_USERNAME` and `NOIP_PASSWORD` are set). Neither file is inside `backups/dxspider-preupgrade-20261202.tar.gz`. Treat that Archive directory and `backups/` as private.

## 1. Host

| Item | Value |
|---|---|
| Host | `srv1849451`, public IP `147.79.74.113` (from captures; confirm in the Hostinger panel) |
| OS | Debian GNU/Linux 13 (trixie), OpenSSH 10.0p2 |
| Admin login | `sysop` (uid 1000, groups `sudo`, `docker`) key-based. Root login is also enabled (`PermitRootLogin yes`), password logins are enabled. |
| Compose project | `/home/sysop/dxspider-prod` |
| Container | `dxspider`, image `dxspider-prod-dxspider:latest` (`sha256:e08b6a159632...`, built 2026-11-16 22:30 UTC), restart `unless-stopped`, runs as `sysop` (uid 1000), workdir `/spider`, entrypoint `/entrypoint.sh` |
| Container base | Debian 12 (bookworm), Perl 5.36.0 |
| Docker network | `dxspider-prod_dxspider_net`, bridge, subnet `172.28.0.0/16` and `fd00:172:28::/64`, IPv6 enabled. Container IP at collection: `172.28.0.2`. |
| Docker daemon | `/etc/docker/daemon.json`: `ipv6: true`, `fixed-cidr-v6: fd00:172:18::/64`, `ip6tables: true` |
| Enabled services | `docker`, `ssh`, `noip-duc` (No-IP dynamic DNS client), `sshd` |
| Not present | `dxspider.service` and `dxspider-web.service` (bare-metal units from the first install are gone) |

## 2. Published ports (live `docker-compose.yml`)

| Host port | Container port | Use |
|---|---|---|
| 23 | 7300 | Standard telnet to the user handler |
| 7300 | 7300 | User handler |
| 7373 | 7300 | Alternative user port |
| 3607 | 8001 | Node handler (ARCluster-style peer port) |
| 8001 | 8001 | Node handler |
| 8080 | 8080 | Web console (ttyd) |

All are published on IPv4 and IPv6. `ss` on the host confirms these listeners, plus `22` (sshd) and `53` (systemd-resolved, loopback). The compose file in `Archive/Debian13Install` only published 7300, 8001, and 8080, so it is out of date.

## 3. Bind mounts and writable state

| Host path | Container path | Contents |
|---|---|---|
| `spider/local` | `/spider/local` | `DXVars.pm`, `Listeners.pm` |
| `spider/local_data` | `/spider/local_data` | `dxusers.db`, `user_json*`, `usdb.v1`, `usdbraw.gz`, `dxqsl.v1j`, `badword.new`, `motd`, `dupefile`, `rbn_cache`, `wcy/`, `wwv/`, `issue` |
| `spider/connect` | `/spider/connect` | Peer connect scripts |
| `spider/local_cmd` | `/spider/local_cmd` | `crontab` and local command overrides |

**Not bind-mounted.** `docker diff` shows these were changed inside the container's writable layer, so a `docker compose up` that recreates the container loses them unless they are copied out first:

- `/spider/filter` (filter/spots, filter/rbn, filter/ann, filter/route, filter/wcy, filter/wwv), restored from `spider/filter`
- `/spider/msg` (`m000001`, `Msgno`, `W1NR`, `distro/`), restored from `spider/msg`
- `/spider/spots` (empty directory)
- `/spider/.git/index` (refreshed by `git status` during collection)

Recommendation for the next compose revision: add bind mounts for `./filter:/spider/filter` and `./msg:/spider/msg`.

Excluded from the restore set and left on the VPS: `local_data/debug` (2.5 GB), `local_data/log` (1.5 GB), `local_data/spots` (101 MB). Spot history refills from partner links.

## 4. DXSpider version and source

- Branch `mojo`, origin `https://github.com/EA3CV/dxspider.git`.
- HEAD `9b55f03ff870d50a9d3e57090dc7408035a4a2b1` ("add DXUser::sync to mojo export_user", 2026-10-23).
- `git status` in the container shows only bind-mount artifacts (`connect/` files), and no edits to the source tree, so no local patch is needed.
- Node callsign and console login: console runs as `W3LPL-9` (from `entrypoint.sh`).

## 5. Container packages (verified in the running container)

| Package | Version |
|---|---|
| Debian | 12 (bookworm) |
| perl | 5.36.0 |
| Mojolicious | 9.31 (`libmojolicious-perl` 9.31+dfsg-1) |
| DBI / DBD::SQLite | 1.643 / 1.72 |
| Net::CIDR::Lite | 0.22 |
| Data::Structure::Util | 0.16 |
| Math::Round | 0.07 |
| IO::Socket::SSL | 2.081 |
| Net::Telnet | 3.05 |
| Digest::SHA | 6.04 |
| Archive::Zip | 1.68 |
| JSON::XS | not installed (JSON::PP is used) |
| git | 1:2.39.5 |
| ttyd | 1.7.7 |

## 6. Crontab-driven jobs and host scheduling

**DXSpider cron** (`spider/local_cmd/crontab`, runs inside the cluster process):

- `run_cmd("connect sk0mmr")` every 2 minutes, even minutes
- `run_cmd("connect sk1mmr")` every 2 minutes, odd minutes
- `run_cmd("connect k1ttt")` every 3 minutes
- `run_cmd("connect da0bcc-7")` every 3 minutes
- `run_cmd("connect w1nr")` every 3 minutes
- `run_cmd("connect sm7iun-1")` every 3 minutes

Each job needs its file in `spider/connect/`. All six are present.

**Host cron:** the `cron` package is **not installed** (`dpkg` shows `un cron`), and there is no `crontab` binary. Nothing in `/etc/cron.d` runs, and there is no sysop or root crontab. The only scheduled work on this VPS is the DXSpider crontab inside the container.

- `/etc/cron.d/docker-builder-prune` (`docker builder prune -f` weekly) and `/etc/cron.d/e2scrub_all` are present but **inactive**. If you want them, install `cron` deliberately. The prune job would remove build cache for future rebuilds.

**Scripts in sysop's home** (not scheduled by any cron file found):

- `getdata.sh`: changes to `~/dxspider-prod/local_data/debug/2026` and extracts PC11 and PC61 lines.
- `monitor_incoming.sh`: runs `sudo tcpdump` on ports 23, 7300, 7373, 8080, and 8001 and writes `/tmp/incoming2.txt`.
- `monitor_incoming.sh` needs `sudo`, which requires a password for `sysop`.
- `noip-duc_3.3.0/`: source for the No-IP client. The running service is `noip-duc.service`. The VPS account file holds the credentials. The local copy is `DXSpider\Archive\noip-duc.env.txt` (section 10). That copy is not in this repository, the restore set, or the backup tar.

## 7. Restore set in this folder

| Path | Contents |
|---|---|
| `docker/Dockerfile` | Pinned recipe: clones `dxspider` and checks out `9b55f03f...` |
| `docker/Dockerfile.live-build687` | Exact copy of the Dockerfile used for the running image |
| `docker/docker-compose.yml` | Live compose file |
| `docker/entrypoint.sh` | Production entrypoint. `WEB_PASS` is the placeholder `????????` until replaced (DEPLOY §1b). |
| `docker/tmp/usdbraw.gz` | Leftover file in the compose directory |
| `spider/local/`, `spider/connect/`, `spider/local_cmd/` | Bind-mounted trees |
| `spider/local_data/` | Node state, as above. `dxusers.db` is a SQLite online backup. |
| `spider/filter/`, `spider/msg/` | Container-only state |
| `host/` | Host cron, services, firewall reports; container state and versions |
| `backups/dxspider-preupgrade-20261202.tar.gz` | Archive of the restore set above, plus the raw collection under `vps-export/` |
| `vps-export/` | Raw collection (project tarball, container tarball, reports) |

**User database**

- `spider/local_data/dxusers.db` was copied with SQLite's online backup API (`sqlite_backup_to_file`) inside the container. It is 74,833,920 bytes and passed `PRAGMA integrity_check`. The live file had an active rollback journal during collection, so a plain file copy would not have been consistent.
- The backup was made in the container's `/tmp` and removed from the container afterwards.

**Known limitation:** the project tarball reported `file changed as we read it` for `local_data`. This is expected while the cluster is running. The database has its own consistent copy. The other live files (`dupefile`, `rbn_cache`, `wcy`, `wwv`) may be a few seconds apart.

**Windows extraction note:** three entries in `container/spider-filter-msg-cmd.tar.gz` are symbolic links, and Windows cannot create them without Developer Mode or administrator rights. They failed with `Invalid argument`: `cmd/dmesg.pl` (to `show/debug_ring.pl`), `cmd/clear/cmd_cache.pl` (to `../load/cmd_cache.pl`), and `cmd/load/qsl.pl` (to `dxqsl.pl`). The other 463 files extracted. The `.tar.gz` holds all 466 files, and it is the copy to restore from on Linux, where the links are recreated.

## 8. Restore into Docker (same version)

1. On the target VPS, create `~/dxspider-prod` and copy `docker/Dockerfile`, `docker/docker-compose.yml`, and `docker/entrypoint.sh` into it. Keep `entrypoint.sh` as the file in `docker/`. Do not replace it with a version from the internet.
2. Copy `spider/local`, `spider/connect`, `spider/local_cmd`, and `spider/local_data` into `~/dxspider-prod/`. Remove `local_data/cluster.lck` if it was copied.
3. Build from the pinned recipe and start:
   ```bash
   cd ~/dxspider-prod
   docker compose build --no-cache
   docker compose up -d
   ```
4. After the container is up, copy `spider/filter` and `spider/msg` into `/spider/filter` and `/spider/msg`, for example with `docker cp`. Then restart.
5. Check the banner: `docker logs dxspider | grep -m1 "DXSpider v"` should show `V1.57 build 687`.

The running image is saved as `backups/dxspider-image-build-687.tar` (`docker save` of `dxspider-prod-dxspider:latest`, image ID `e08b6a159632`). Every blob's SHA-256 was checked against its file name. To use it on a host with Docker: `docker load -i dxspider-image-build-687.tar`. It has no `dxspider:build-687` tag on the VPS yet, because tagging there would change the server.

## 9. Bare-metal Debian reinstall

Use Debian 12 to match the library versions in section 5. Debian 13 installs newer packages with the same names.

```bash
sudo apt-get install -y git build-essential procps net-tools ca-certificates curl \
  perl libdbi-perl libdbd-sqlite3-perl libdigest-sha-perl libio-socket-ssl-perl \
  libio-socket-inet6-perl libnet-telnet-perl libjson-perl libcache-lru-perl \
  libdata-structure-util-perl libtimedate-perl libmojolicious-perl libmath-round-perl \
  libarchive-zip-perl libcurses-perl libnet-cidr-lite-perl
sudo useradd -m -u 1000 -s /bin/bash sysop   # if not present
sudo -u sysop git clone https://github.com/EA3CV/dxspider.git /home/sysop/spider
sudo -u sysop git -C /home/sysop/spider checkout 9b55f03ff870d50a9d3e57090dc7408035a4a2b1
sudo ln -s /home/sysop/spider /spider
```

Copy `spider/local`, `spider/connect`, `spider/local_cmd`, `spider/local_data`, `spider/filter`, and `spider/msg` into `/spider/` as the `sysop` user. Then run the cluster:

```bash
cd /spider && perl -I/spider/local -I/spider/perl /spider/perl/cluster.pl
```

For a systemd unit, use `WorkingDirectory=/spider`, `User=sysop`, `ExecStartPre=-/bin/rm -f /spider/local_data/cluster.lck`, and `ExecStart=/usr/bin/perl -I/spider/local -I/spider/perl /spider/perl/cluster.pl`.

The web console uses the same `ttyd` 1.7.7 binary as the container. Start it with the command in `docker/entrypoint.sh`. That file reads `WEB_PASS`, which is the placeholder `????????` until replaced (DEPLOY §1b). Do not copy a real password into this document.

Host port mapping, which replaces Docker's published ports: redirect `23` and `7373` to `7300`, and `3607` to `8001`. Leave `7300`, `8001`, `8080`, and `22` open.

## 10. Root-only collection (done) and the Hostinger panel

Collected over SSH as root on this date, saved to `host/root-and-firewall.txt`:

- **Linux firewall:** `nftables` is enabled and active. `/etc/nftables.conf` defines the `host_block` table, which drops a list of abusive source addresses (all ports, or ports 23 and 7373 for specific sources). The live ruleset matches the file.
- **Docker NAT rules** (`iptables-nft` and `nft`): these redirect the published ports to `172.28.0.2`. The IPv4 rules match the compose file. The IPv6 rules are listed with `XT target "DNAT" not found`, so IPv6 port forwarding is unverified. Test it before relying on IPv6.
- **Forwarding policy:** `FORWARD` is `DROP` by default, and Docker's chains accept traffic for the bridge.
- **No `ufw`, no `firewalld`.**
- **sshd:** port 22, `PermitRootLogin yes`, `PasswordAuthentication yes`, public key auth on.

**No-IP credentials:** On the VPS, `/etc/default/noip-duc` contains the account name and password for the dynamic DNS client (`w3lpl.net`, `dxc.w3lpl.net`). The checked local copy is `DXSpider\Archive\noip-duc.env.txt` on the operator PC, and `NOIP_USERNAME` and `NOIP_PASSWORD` are set there in plain text. That file is not in this repository and is not inside `backups/dxspider-preupgrade-20261202.tar.gz`. The `noip-duc` service is running.

**Still outside the VM:** if a Hostinger hPanel firewall is **enabled**, its rules are not visible over SSH — check that panel. If no hPanel firewall was created, skip that UI and use the §3b path / Linux checks in `DEPLOY_BUILD940_VPS.md` (listeners, live nft/iptables, on-box refuse vs external timeout).

## 11. Changes made during collection

- Read-only SSH as `sysop`. The host key was accepted after checking its fingerprint `SHA256:GW92tZVqZiLIw4IMuZF5syyqkxenG6Yr7pZjcXWdbKE`.
- At your direction, root copied `/root/.ssh/authorized_keys` to `/home/sysop/.ssh/authorized_keys` (the Hostinger key only; permissions 600, owned by sysop).
- A stray `/tmp/x` was created on the VPS by mistake during a database test and deleted. Nothing else was written on the host.
- `git status` in the container refreshed `/spider/.git/index`.
- The SQLite backup was written to the container's `/tmp` and removed afterwards.
- No DXSpider console session was opened. Nothing was restarted, rebuilt, or exported.

## 12. Startup requirements and sandbox validation (2026-12-02)

**Startup requirements found by testing build 687 (sandbox, no changes to DXSpider source):**

1. **IPv6 must be enabled on the Docker network.** `Listeners.pm` binds `::` for ports 7300 and 8001. On a network without IPv6 the node exits with `Can't create listen socket: Address family for hostname not supported`. The production compose file already sets `enable_ipv6: true`. Keep it in any rebuild.
2. **Startup contacts two internet hosts, and the node exits if either fails.** With `$clusteraddr` at its default `127.0.0.1`:
   - `DXProt.pm` (around line 268) runs `find_external_ipaddr()`, an HTTP GET to `http://ifconfig.me/ip`. It has no error handling.
   - `cluster.pl` (around line 831) runs `find_local_ipaddr()`, which connects to `example.com:80` and reads back the local address. This address is added to `@localhost_names`. It is not sent anywhere.
   
   Each restart of the production node depends on those two sites being reachable. A local network without internet access will not start the node as configured.

**Sandbox validation (throwaway copy, `C:\Users\mbdev\Hamradio\Sandbox`):**

- The image `dxspider-prod-dxspider:latest` (`e08b6a159632`) was loaded from `backups/dxspider-image-build-687.tar`.
- The database was seeded from `spider/local_data/dxusers.db` and matches the capture byte for byte (SHA-256 `CEBB1A4C…E8DE`). `PRAGMA integrity_check` returned `ok`, with 177,254 user rows.
- The DXSpider container runs on a Docker network with `internal: true`. From inside it, DNS for external names fails, there is no default route, and connections to public IPv4 and IPv6 addresses and to the host gateway are blocked.
- `ifconfig.me` and `example.com` are answered by a local stub on that isolated network (`docker/ifconfig-stub.sh`). This is the only way the node started without internet access.
- The node was reached from Windows with `telnet 127.0.0.1 7300`. The login banner reported `running DXSpider V1.57 build 687` and `Capabilities: ve7cc rbn`. `sh/ver` reported `mojo/9b55f03f[r]`. Listeners were up on 7300 and 8001.
- `docker stop` completed in 1.3 seconds with exit code 0. After a restart the database was intact.
- Results are in `Sandbox\results\test-20261202-210750.txt`.

The sandbox compose file and scripts are in `C:\Users\mbdev\Hamradio\Sandbox\`, not in this folder.
