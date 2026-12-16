# Upgrade port map

The live VPS does not publish port 7381. The build 940 container keeps every production port and adds only `127.0.0.1:17381` for the Admin relay. Public Admin is host Caddy on 443. Production cutover to 940 was run; keep DEPLOY current for rollback and ops.

Before a rebuild, replace `WEB_PASS='????????'` in `entrypoint.sh` and the ACME `email` placeholder in `Caddyfile`. See `DEPLOY_BUILD940_VPS.md` §1b and §3b. Do not commit secrets. ttyd on 8080 uses HTTP Basic (`sysop` + `WEB_PASS`); Admin UI is `https://w3lpl.net/` as `W3LPL-9` with the same string after §7c `set/password`. Partner connect-script SSIDs are separate from Admin login. Admin Registration `registration_unavailable` with `$reg_enable` off is expected (DEPLOY §7d); not a cutover enablement step.

Checked against the running systems, not the draft notes in this repository.

## Production VPS (running now)

`docker ps` on the production node publishes these ports on IPv4 and IPv6. Port 7381 is not published.

| Host port | Container port | Purpose |
|-----------|----------------|---------|
| 23 | 7300 | Standard telnet for users |
| 7300 | 7300 | DXSpider user telnet |
| 7373 | 7300 | Alternate user telnet |
| 3607 | 8001 | Incoming node (ARCluster) |
| 8001 | 8001 | Node-to-node |
| 8080 | 8080 | Web terminal (ttyd) |

The live compose file matches that map: `23:7300`, `7300:7300`, `7373:7300`, `3607:8001`, `8001:8001`, `8080:8080`, with IPv6 enabled.

## Upgrade sandbox (checked 2026-12-06)

The sandbox container serves DXWeb Admin on `127.0.0.1:7381` and a relay on `17381`. Port 7381 is not published to the host. Caddy, in its own container, publishes `127.0.0.1:443`. A browser on this PC opened `https://dxadmin.localhost/` and got the Admin UI. That certificate is Caddy’s local CA, not Let’s Encrypt.

The user and node gates remain on `127.0.0.1` only: 23, 7300, and 7373 to container 7300; 3607 and 8001 to container 8001; 8080 for ttyd.

## Upgrade container

The upgrade container keeps every production publish. It does not publish 7381. It adds `127.0.0.1:17381:17381` so host Caddy can reach the Admin relay.

| Host port | Container port | Purpose |
|-----------|----------------|---------|
| 23 | 7300 | Standard telnet for users |
| 7300 | 7300 | DXSpider user telnet |
| 7373 | 7300 | Alternate user telnet |
| 3607 | 8001 | Incoming node |
| 8001 | 8001 | Node-to-node |
| 8080 | 8080 | Web terminal (ttyd), still plain HTTP |
| 127.0.0.1:17381 | 17381 | Admin relay for Caddy. Not a public port |

`production-vps/` matches the live port map and does not publish 7381 or 17381. `build-940/docker-compose.940.yml` adds the localhost relay. Do not add 7381 to `production-vps/`.

Host Caddy listens on 80 and 443 and proxies `https://w3lpl.net/` to `127.0.0.1:17381`. §3b’s path / Linux firewall check covers 80 and 443 (listeners, host nft/iptables, refuse vs timeout). Touch the Hostinger hPanel firewall only if that panel firewall is enabled. Do not publish 7380, 7381, or 17381 to the internet. The steps are in `DEPLOY_BUILD940_VPS.md` §3b and §6a.

Do not drop 23, 7373, or 3607. The DXWeb server on port 7380 is not published.

After deploy, `docker ps` should show:

```text
0.0.0.0:23->7300/tcp
0.0.0.0:7300->7300/tcp
0.0.0.0:7373->7300/tcp
0.0.0.0:3607->8001/tcp
0.0.0.0:8001->8001/tcp
0.0.0.0:8080->8080/tcp
127.0.0.1:17381->17381/tcp
```

The same mappings, except `17381`, should appear on `[::]` when IPv6 is enabled, as they do on the production VPS today for the ports it already publishes. Port 17381 stays on IPv4 localhost.

## Example crontab

The added lines are an example. Change the times. Each sysop can also change how often a group runs. Keplerian elements and `set/external_ip` are left out. The live VPS crontab is unchanged until the upgrade is applied. The full example is in `DEPLOY_BUILD940_VPS.md` §1a and in `local_cmd/crontab`.

Upstream (`cmd/Commands_en.hlp`) asks each node to choose its own bad-list download minute so every node does not fetch at the same time:

> choose a random minute between 15 and 40

Use a minute other than the sample minute **24**. Give each download its own minute. The help text also says not to assume a download has finished before a later `load/bad*` job.

In the example, bad lists run once a day in the 06:00 UTC hour, one minute each: **16, 18, 23, 26, 29, 30, 31, 37, 39, 40**. The loads run together at **06:50 UTC**. Weekly is enough if you want a longer interval. CTY.DAT is daily at **03:00 UTC**. USDB, the FCC callsign database, is weekly on Monday at **07:00 UTC**. `load/usdb` pauses the node for several minutes. Weekday `0` is Sunday and `6` is Saturday.
