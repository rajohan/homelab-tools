# IT-Tools ASCII and manifest fixes

The official image remains pinned in `compose.yaml`. The read-only startup hook
`ascii-font-fix.sh` applies guarded corrections in its disposable container filesystem. No
custom image, host-side asset copy, secret, or additional service is required.

## Why this is needed

IT-Tools sets figlet's `fontPath` to `//unpkg.com/figlet@1.6.0/fonts/`, but figlet
adds another slash before the font name. The resulting `fonts//1Row.flf` request
returns HTTP 404 without a CORS header. Removing the trailing slash makes the
request succeed. This does not disable CORS or weaken any access control.

The bundled figlet also crashes when the requested width is narrower than one
glyph. The hook backports upstream's `breakWord` fallback: put that glyph on its
own line and continue, even if the glyph exceeds the requested width. Previously
successful output remains unchanged; wrapping is not disabled.

The manifest link receives `crossorigin="use-credentials"` so its request includes
the existing login session. It remains behind Authelia, with no public bypass.
The service worker's revisions for the ASCII bundle and `index.html` are updated
to their corrected hashes so a normal worker update replaces old cached copies.

Only the ASCII bundle, the manifest link in `index.html`, and those two cache
revisions in `sw.js` change. The `/c-lib` route, navigation, Authelia rules, DNS,
certificates, and other tools are intentionally unchanged. Fonts still load from
unpkg in the browser, as upstream intended.

## Updating or removing the fix

- The hook verifies all three input hashes before changing anything, and verifies
  corrected hashes afterward. Repeated starts are idempotent. The first URL-only
  workaround is also recognized as an input.
- A different or missing asset stops startup instead of blindly modifying a new
  release. Check upstream's ASCII tool and test font loading when updating the
  image. Remove this hook and its Compose mount if the new release fixes the URL.
- To remove the workaround, remove the volume entry and recreate only `it-tools`.
  Recreation restores the official image's unmodified assets.
- After deployment, reload an already-open page to let the updated service worker
  install, then reopen it. Ordinary HTTP cache clearing alone does not necessarily
  clear a service worker's precache. User input/settings are not deleted.

Upstream source:
https://github.com/CorentinTh/it-tools/blob/main/src/tools/ascii-text-drawer/ascii-text-drawer.vue

Upstream wrapping fix:
https://github.com/patorjk/figlet.js/blob/main/src/figlet.ts

Authenticated manifests:
https://developer.mozilla.org/en-US/docs/Web/Progressive_web_apps/Manifest

## Authenticated deployment

The offline PWA worker is retired by `logout-worker.js`, served at `/sw.js`. Only generated Workbox caches are removed; user preferences remain. `auth-cache.conf` prevents HTML reuse after logout and revalidates other assets. Keep the private Edge GET/HEAD exception for `/sw.js` so a logged-out browser can remove its previous offline worker. No application endpoint bypasses authentication.
