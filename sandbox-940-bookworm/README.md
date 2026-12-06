# Sandbox: build 940 on Debian 12 (bookworm)

Isolated test image `dxsandbox/dxspider:940`, built from `Dockerfile.940`.

- Base: `debian:bookworm-slim`
- Source: `git://scm.dxcluster.org/spider` at commit `83bb14958536748a81ba22bb205536ab761250d1` (build 940)
- Bad lists are fetched at build time from `http://dxspider.dxcluster.net/download/`
- The cluster container is on an internal Docker network with no gateway. `ifconfig-stub.sh` answers `example.com:80` so startup can resolve a local address without internet.
- Socat gates publish the upgrade port map on `127.0.0.1` only: 23, 7300, and 7373 to container 7300; 3607 and 8001 to container 8001; 8080 for ttyd; 7381 for DXWeb Admin.
- `entrypoint.sh` starts ttyd and DXWeb Admin. `WEB_PASS` is `????????`.

`compose.yml` defaults to `dxsandbox/dxspider:940`. Override with `DX_IMAGE` if needed.

The sandbox that was left running, and the one the deploy notes treat as the check, is the Debian 13 tree in `sandbox-940-trixie/`.
