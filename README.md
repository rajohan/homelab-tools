# Homelab tools on Main

OpenSpeedTest, IT-Tools, Shlink, its management client and its private cache.
For daily operation and troubleshooting, open
[Tools in Knowledge](https://dashboard.home.rajohan.no/knowledge?manual=tools).
The [shared Compose guide](https://github.com/rajohan/homelab/blob/main/docs/stack-publication.md)
covers project conventions, updates and publication.

## Install or recover without Dashboard

1. Restore the reviewed project at `/srv/workspaces/homelab-tools` on Main.
   This is the live Compose directory. Keep the project name and pinned
   images. Install the host tool and files from
   the same release using the shared guide above. Include `homelab-tools-backends.service` and `homelab-tools.service`.
2. Restore the scoped Doppler input for `rajohan/apps_homelab_tools`.
   [doppler-keys.txt](doppler-keys.txt) lists the required names. Keep the
   read token at `/etc/doppler/rajohan-apps_homelab_tools.token` and the
   encrypted fallback under
   `/var/lib/homelab-app-secrets/apps_homelab_tools/`. Preserve ownership
   and permissions. Seed the fallback after a token change. Never commit
   credentials, resolved environments, data or unfiltered logs.
3. Restore Shlink's PostgreSQL database on DB. Verify PgBouncer and the
   [TLS settings](apps/shlink/database-tls.global.php). Keep the
   [backend firewall](infrastructure/homelab-tools-backends.nft) in place.
   The cache can be rebuilt.
4. With deployment approval, start `homelab-tools.service` on Main. It runs
   `homelab-host stack tools up` as the deployment user. Verify all five
   services and test a known short link. Confirm management and its API
   require private access and Homelab Auth before reconnecting clients.
   The web client contains its API credential.

Review [Edge routing](https://github.com/rajohan/homelab/blob/main/backend/host/files/edge/etc/homelab-edge/dynamic/homelab-tools.yml)
and the [Homelab Auth policy](https://github.com/rajohan/homelab/blob/main/apps/auth/config/access-policy.homelab.yml)
when restoring access. Keep public short links separate from management.
