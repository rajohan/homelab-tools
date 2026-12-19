// Retire the upstream offline worker on this authenticated installation.
self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", (event) => {
    event.waitUntil(
        (async () => {
            // Only generated Workbox app caches; local preferences are not touched.
            const names = await caches.keys();
            await Promise.all(
                names
                    .filter((name) => name.startsWith("workbox-"))
                    .map((name) => caches.delete(name))
            );
            const pages = await self.clients.matchAll({ type: "window" });
            await self.registration.unregister();
            // Only already-controlled pages need to leave their old offline shell.
            await Promise.all(pages.map((page) => page.navigate(page.url)));
        })()
    );
});
