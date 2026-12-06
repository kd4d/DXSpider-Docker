# Upgrade port map

The live VPS does not publish port 7381. The build 940 container keeps every production port and adds 7381. That cutover has not been run.

Before that build, replace `WEB_PASS='????????'` in `entrypoint.sh`. See `DEPLOY_BUILD940_VPS.md` §1b and §3b. Do not commit the real password. §3b lists every host change (not only TCP 7381). §6a starts `admin.pl` in the container. After 940 is up, set the `W3LPL-9` DXSpider password (§7c).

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

## Upgrade sandbox (running now)

The sandbox container serves DXWeb Admin. `http://127.0.0.1:7381/` returns HTTP 200. The sandbox gate publishes `127.0.0.1:7381->7381`. The sandbox entrypoint starts `admin.pl` after cluster port 27754 is up, with `DXWEB_PORT=7381`.

The sandbox is isolated. The same upgrade port map is published there on `127.0.0.1` only, through socat gates: 23, 7300, and 7373 to container 7300; 3607 and 8001 to container 8001; 8080 for the web terminal; 7381 for DXWeb Admin.

## Upgrade container

The upgrade container keeps every production publish and adds 7381.

| Host port | Container port | Purpose |
|-----------|----------------|---------|
| 23 | 7300 | Standard telnet for users |
| 7300 | 7300 | DXSpider user telnet |
| 7373 | 7300 | Alternate user telnet |
| 3607 | 8001 | Incoming node |
| 8001 | 8001 | Node-to-node |
| 8080 | 8080 | Web terminal (ttyd) |
| 7381 | 7381 | DXWeb Admin |

`production-vps/` matches the live port map and does not publish 7381. `build-940/docker-compose.940.yml` adds 7381 on top of those ports. The sandbox compose files publish that same map on `127.0.0.1` only. Do not add 7381 to `production-vps/`.

Do not drop 23, 7373, or 3607 when adding 7381. Also allow TCP 7381 on the provider firewall. The DXWeb server on port 7380 is not published.

After deploy, `docker ps` should show:

```text
0.0.0.0:23->7300/tcp
0.0.0.0:7300->7300/tcp
0.0.0.0:7373->7300/tcp
0.0.0.0:3607->8001/tcp
0.0.0.0:8001->8001/tcp
0.0.0.0:8080->8080/tcp
0.0.0.0:7381->7381/tcp
```

The same mappings should appear on `[::]` when IPv6 is enabled, as they do on the production VPS today for the ports it already publishes.

## Bad-list downloads

Upstream (`cmd/Commands_en.hlp`) asks each node to choose its own download minute so every node does not fetch at the same time:

> choose a random minute between 15 and 40

The sample line uses minute **24**. Do not use 24. Do not give two downloads the same minute. The help text also says not to assume a download has finished before a later `load/bad*` job.

This node's lists download once a day in the 06:00 UTC hour, one minute each: **16, 18, 23, 26, 29, 30, 31, 37, 39, 40**. The loads run together at **06:50 UTC**, after the 06:40 download. The lines are in `spider/local_cmd/crontab` (see DEPLOY §1a). The live VPS crontab is unchanged until the upgrade is applied.
