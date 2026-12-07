# DXSpider-Docker

Docker configurations for the W3LPL DXSpider node, kept in separate directories so the running VPS recipe is not mixed with the sandboxes or with the build 940 upgrade.

The upgrade has been prepared and checked on the local sandbox. It has not been applied to the live VPS.

## Repository layout

| Path | Contents |
|------|----------|
| `production-vps/` | Docker files and crontab for the running node (build 687). No port 7381. `connect/` is an archive only; the upgrade does not read it. `da0bcc-7` and `sm7iun-1` use `????????` in place of the partner password. |
| `sandbox-940-bookworm/` | Isolated Debian 12 sandbox for build 940 (`dxsandbox/dxspider:940`). |
| `sandbox-940-trixie/` | Isolated Debian 13 sandbox for build 940 (`dxsandbox/dxspider:940-trixie`). This is the sandbox that was left running. |
| `build-940/` | Production upgrade recipe. Live ports stay. Admin is reached through host Caddy on 443, not by publishing 7381. |
| `NOTICE` | Development / provenance (plain text; matches **Development and provenance** below, including the `X-Project-AI-Assistance:` line) |

## Passwords

`WEB_PASS='????????'` is in each `entrypoint.sh`. The two build 687 Dockerfiles bake `sysop:????????` into the image. The build 940 and sandbox Dockerfiles do not embed a password; they use `entrypoint.sh`. Set a real password before building. Do not commit it. The files to edit are listed in `build-940/docs/DEPLOY_BUILD940_VPS.md` §1b.

## Development and provenance

X-Project-AI-Assistance: substantial; human-review=validated

This project was developed with substantial assistance from AI coding tools, with human review, integration, and testing.

Verification of AI-generated logic was performed by the maintainer through manual code review and through functional testing, to the extent the maintainer performed them, toward alignment with project goals and applicable technical standards.

## Copyright

Copyright (c) 2026 Mark Bailey

These are operator Docker files and deploy notes for one amateur radio node. DXSpider itself remains the upstream project. This repository does not yet include a license file.
