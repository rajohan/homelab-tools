# Homelab tools

Single production project on Main: `/srv/workspaces/homelab-tools`. There is no separate dev stack or duplicated database instance.

| Service           | Address                           | Access                 |
| ----------------- | --------------------------------- | ---------------------- |
| OpenSpeedTest     | https://speedtest.home.rajohan.no | LAN/Meshnet + Authelia |
| IT-Tools          | https://tools.home.rajohan.no     | LAN/Meshnet + Authelia |
| Shlink management | https://links.home.rajohan.no     | LAN/Meshnet + Authelia |
| Short links       | https://go.rajohan.no/CODE        | Public redirects only  |

## Everyday administration

```sh
cd /srv/workspaces/homelab-tools
docker compose ps
docker compose up -d
docker compose logs --tail 100 shlink
```

When direnv loads `.envrc`, it runs `homelab-host stack tools environment shell`. This Rust command reads only `HOMELAB_TOOLS_DB_SHLINK_PASSWORD`, `HOMELAB_TOOLS_SHLINK_API_KEY`, and `HOMELAB_TOOLS_VALKEY_PASSWORD` from Doppler `rajohan/apps_homelab_tools`. The stack-scoped read token remains at `/etc/doppler/rajohan-apps_homelab_tools.token`; no token or exported secret file belongs in this repository. Do not publish `docker compose config` or container environment output: those can contain resolved credentials.

`homelab-tools.service` loads fresh Doppler values on startup. Docker restart policies recover existing containers independently of Doppler. Deployments use Doppler's encrypted fallback if retrieval is unavailable; they fail closed if neither source is usable. Image references are pinned by digest; update them deliberately, then pull/recreate the affected service. No custom images are used. IT-Tools has a checksum-guarded startup correction for its ASCII font URL; see `apps/it-tools/README.md` before updating it.

## Infrastructure

- Edge's existing Traefik wildcard certificates cover all four names and renew automatically. Routing is in `/etc/homelab-edge/dynamic/tools.yml`; the existing Authelia private two-factor rule covers management.
- Backend ports 18100–18103 accept forwarded traffic only from Edge and Monitor. The public hostname accepts GET/HEAD short-code redirects, not the management API. Multi-segment short codes are intentionally disabled.
- Shlink uses database `shlink`, role `shlink_app`, through `db.home.rajohan.no:6432`. The role is limited to this database, with a four-connection application pool. The additional `database-tls.global.php` configuration enables certificate and hostname verification; upstream's encryption toggle alone trusts arbitrary certificates.
- All authoritative Shlink data is in PostgreSQL. Container caches are disposable. Normal selected logical dumps include Shlink, and nightly PBS VM backups cover both Main's project and DB's data. OpenSpeedTest and IT-Tools are stateless.
- The official web client generates `servers.json` with its API key inside the container. Both it and the API are private and behind Authelia. Anyone with an authenticated management session can access that key; never expose this client publicly or share the key.
- Existing application health metrics, alerts, and sanitized Loki journal collection include all five containers. Local journald retention limits apply; raw URLs or credentials are not sent to Loki.
- OpenSpeedTest measures the client-to-home-server path (through Edge), not an automatic test of the ISP's advertised speed. Running a test can temporarily consume substantial network bandwidth.
- Visit IP anonymization is enabled. Geolocation is disabled because no MaxMind license key was requested. Title auto-fetching is disabled; titles can be entered manually.

All project files are editable in the Homelab code-server workspace. Saving Compose does not automatically restart services.

## Compose style

Use four spaces and LF in both Homelab stacks. Start each service with the pinned
image, runtime and dependencies. Follow with environment, command, networking,
storage, permissions and resource limits. Put health checks and logging last.
Use long port mappings with explicit host addresses and quote published ports.
Keep commands and order-sensitive lists intact.

Check whitespace with `bun --no-env-file fmt --no-script --check compose.yaml "apps/*/compose.yaml"`.
For formatting changes, compare `docker compose config --hash '*'` before and
after in the same directory with the same environment.

## Git

The complete nonsecret project is published at
[rajohan/homelab-tools](https://github.com/rajohan/homelab-tools). This directory is not a Git
checkout and nothing is pulled into it. Edit here, apply with the host tool, then commit the
same change to the repository as Mira. The dashboard's pin publisher commits verified image
pins to the same `apps/<app>/compose.yaml` files, so each of them keeps exactly one service
with a literal image pin. `data/`, tokens and keys are never published.

## Shlink Valkey cache

`valkey-shlink` uses the official Valkey 8.1.10 image pinned by digest. Shlink
uses it for supported cache/shared-lock operations, through `REDIS_SERVERS`.
It has its own Doppler credential and private internal `cache` network; no
cache port is published and it is independent of the homelab-services project.
The URI-encoded password is derived only in memory by `homelab-host stack tools environment`.
The cache has a 64 MiB no-eviction budget and a 128 MiB container limit.
It is disposable; authoritative short links and visits remain in PostgreSQL.
Pub/Sub was not enabled because this deployment has no consumer for it.

## Scoped secrets and offline recovery

`doppler-keys.txt` lists only the required input names. The app config contains
direct references to canonical `rajohan/prd` values; its read-only token cannot
read `prd` or another app config. Native application variable names are mapped
in `.env` files and do not need to match the Doppler names.

`homelab-host` uses the Doppler CLI's encrypted fallback at
`/var/lib/homelab-app-secrets/apps_homelab_tools/doppler.encrypted.json`. The deployment
user alone can read this cache. The token remains outside the project; neither
plaintext exports nor a project-local `.secrets` folder are created. After a
token rotation, seed the new cache before retiring the old token. PBS covers
the token and encrypted cache. Existing containers are not restarted by a
credential read or a source-file edit.

## PHP security review — 2026-10-22

Shlink 5.1.7 currently bundles PHP 8.5.7. PHP's CVE-2026-109618 and
CVE-2026-109619 fixes require PHP 8.5.12 (or another patched branch).
Shlink announced 5.1.8 with this fix, but its official container publication
failed: https://github.com/shlinkio/shlink/actions/runs/39652402614 .
At review time both Docker Hub and GHCR still served the existing 5.1.7 digest,
and the 5.1.8 tags were unavailable. Pulling latest did not repair PHP.

The operator explicitly chose to keep Shlink running while waiting for the
official fixed image. No image/configuration patch or custom build was made,
and this installation must not be considered patched. Install a verified
official fixed image when published, retain a digest pin, and verify PHP inside
the recreated container. Nextcloud's separate native PHP-FPM already runs
8.4.27-1~deb13u1, installed by unattended-upgrades at 06:43 on 2026-10-22.
No additional PHP runtime was found on the other surveyed homelab hosts or
their running containers.

`doppler-keys.txt` contains the exact required names in the scoped Doppler configuration. Compose uses the same names and maps credentials to each application’s native environment.
