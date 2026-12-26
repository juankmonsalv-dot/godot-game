// Installable, offline web version: registers sw.js, offers the install button and applies updates.
(function () {
	'use strict';
	if (!('serviceWorker' in navigator)) {
		return;
	}
	// Later than this the player is probably in a run: a new version then waits for the next launch.
	const MENU_MS = 60000;
	const started = performance.now();
	let applying = false;

	function toast(text, seconds, onTap) {
		const old = document.getElementById('pwa-toast');
		if (old) {
			old.remove();
		}
		const box = document.createElement(onTap ? 'button' : 'div');
		box.id = 'pwa-toast';
		box.textContent = text;
		box.style.cssText = 'position:fixed;left:50%;bottom:12px;transform:translateX(-50%);z-index:10;'
			+ 'padding:10px 18px;border:2px solid #8eeaff;background:#0a0c22;color:#fff;'
			+ 'font:16px monospace;white-space:nowrap;' + (onTap ? 'cursor:pointer' : 'pointer-events:none');
		if (onTap) {
			box.addEventListener('click', function () {
				box.remove();
				const canvas = document.getElementById('canvas');
				if (canvas) {
					canvas.focus();
				}
				onTap();
			});
		}
		document.body.appendChild(box);
		setTimeout(function () { box.remove(); }, seconds * 1000);
	}

	function apply(worker) {
		applying = true;
		worker.postMessage('apply');
	}

	function watch(worker) {
		const update = Boolean(navigator.serviceWorker.controller);
		worker.addEventListener('statechange', function () {
			if (worker.state === 'installed' && update) {
				if (performance.now() - started < MENU_MS) {
					toast('Nueva versión lista · Toca para actualizar', 20, function () { apply(worker); });
				}
			} else if (worker.state === 'activated' && !update) {
				toast('Descargado: ya puedes jugar sin conexión', 6);
			}
		});
	}

	navigator.serviceWorker.addEventListener('controllerchange', function () {
		if (applying) {
			location.reload();
		}
	});

	window.addEventListener('beforeinstallprompt', function (event) {
		event.preventDefault();
		toast('Instalar el juego en este dispositivo', 20, function () { event.prompt(); });
	});

	async function register() {
		const registration = await navigator.serviceWorker.register('sw.js', { updateViaCache: 'none' });
		if (registration.waiting && navigator.serviceWorker.controller) {
			apply(registration.waiting);  // downloaded on an earlier visit
			return;
		}
		if (registration.installing) {
			watch(registration.installing);
		}
		registration.addEventListener('updatefound', function () { watch(registration.installing); });
		if (navigator.storage && navigator.storage.persist) {
			navigator.storage.persist();  // keeps the download and the saved progress from being evicted
		}
		if (navigator.serviceWorker.controller) {
			registration.update().catch(function () {});  // offline: play what is downloaded
		}
	}

	register().catch(function (error) { console.warn('PWA:', error); });
})();
