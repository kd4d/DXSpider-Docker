# Production VPS

This is the Docker configuration of the running node. It is Debian 12 (bookworm) inside the container, DXSpider V1.57 build 687, git commit `9b55f03ff870d50a9d3e57090dc7408035a4a2b1`. The host project is `/home/sysop/dxspider-prod`, container name `dxspider`.

`docker-compose.yml` publishes the live port map on IPv4 and IPv6:

| Host | Container | Use |
|------|-----------|-----|
| 23, 7300, 7373 | 7300 | User telnet |
| 3607, 8001 | 8001 | Node links. 3607 is the incoming ARCluster / K3LR door onto the same listener as 8001. |
| 8080 | 8080 | ttyd web console |

Port 7381 is not published. Do not add it to this directory.

`Dockerfile` pins that build 687 commit. `Dockerfile.live-build687` is the unpinned `mojo` branch recipe kept beside it. Both bake a ttyd-only entrypoint (no DXWeb Admin). The ttyd password in those files is the placeholder `????????`. The image `EXPOSE` line lists 7300 and 8080; compose is what publishes 8001 and the extra host doors.

`local_cmd/crontab` is the captured production schedule: the six partner `connect` jobs only. It has no bad-list downloads. That schedule is still what the live node runs.

`connect/` is an archive of the six partner scripts. The upgrade does not read this directory. The scripts that run are the ones already on the VPS at `/home/sysop/dxspider-prod/connect/`. `da0bcc-7` and `sm7iun-1` in this archive contain `????????` where the VPS file has the partner password.
