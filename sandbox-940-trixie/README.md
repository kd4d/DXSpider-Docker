# Sandbox: build 940 on Debian 13 (trixie)

This is the sandbox that was checked and left running. Image `dxsandbox/dxspider:940-trixie`, built from `Dockerfile.940-trixie`.

- Base: `debian:trixie-slim` (Perl 5.40)
- Same source pin as the bookworm sandbox: `git://scm.dxcluster.org/spider` commit `83bb14958536748a81ba22bb205536ab761250d1`
- Same official bad-list seed, and the same warning if `W3LPL` appears in `badspotter`
- `Dockerfile.940-trixie-ssh` is a thin overlay that adds OpenSSH onto an already built `940-trixie` image. The full Dockerfile already installs those packages for a clean rebuild.
- The cluster container stays on an internal network. Gates publish the full upgrade port map on `127.0.0.1` only, including 7381 for DXWeb Admin. Nothing here is published on a public address.
- `entrypoint.sh` starts loopback `sshd`, ttyd on 8080, and `admin.pl` on 7381 after internal port 27754 is up. `WEB_PASS` is `????????`.

`compose.yml` defaults to `dxsandbox/dxspider:940-trixie`. This tree does not replace the production VPS configuration.
