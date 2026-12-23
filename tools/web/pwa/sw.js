// Offline copy of the game. tools/web/make_pwa.py fills in FILES (name -> sha256) on every build.
// Every file is stored under its hash, so an update only downloads what changed and a half-finished
// download carries on where it stopped. A new version waits until pwa.js says it can take over.
const FILES = /*FILES*/{};
const CACHE = 'oleada-files';
const ROOT = new URL('./', self.location).href;
const key = (name) => ROOT + name + '?sha=' + FILES[name];

async function download(cache, name) {
	if (await cache.match(key(name))) {
		return;
	}
	const response = await fetch(ROOT + name, { cache: 'no-cache' });
	if (!response.ok) {
		throw new Error(name + ': HTTP ' + response.status);
	}
	const body = await response.arrayBuffer();
	const digest = new Uint8Array(await crypto.subtle.digest('SHA-256', body));
	const sha = Array.from(digest, (b) => b.toString(16).padStart(2, '0')).join('');
	if (sha !== FILES[name]) {
		throw new Error(name + ': the server still has another version');
	}
	const headers = { 'Content-Type': response.headers.get('Content-Type') || '', 'Content-Length': String(body.byteLength) };
	await cache.put(key(name), new Response(body, { headers }));
}

self.addEventListener('install', (event) => {
	event.waitUntil((async () => {
		const cache = await caches.open(CACHE);
		for (const name of Object.keys(FILES)) {
			await download(cache, name);
		}
	})());
});

self.addEventListener('activate', (event) => {
	event.waitUntil((async () => {
		const cache = await caches.open(CACHE);
		const current = new Set(Object.keys(FILES).map(key));
		for (const request of await cache.keys()) {
			if (!current.has(request.url)) {
				await cache.delete(request);
			}
		}
		await self.clients.claim();
	})());
});

self.addEventListener('message', (event) => {
	if (event.data === 'apply') {
		self.skipWaiting();
	}
});

self.addEventListener('fetch', (event) => {
	const request = event.request;
	if (request.method !== 'GET' || !request.url.startsWith(ROOT)) {
		return;
	}
	const path = new URL(request.url).pathname.slice(new URL(ROOT).pathname.length);
	const name = path === '' ? 'index.html' : path;
	if (!(name in FILES)) {
		return;
	}
	event.respondWith((async () => {
		const cache = await caches.open(CACHE);
		return (await cache.match(key(name))) || fetch(request);
	})());
});
