// Protege la partida en el navegador: gesto «atrás», pantalla que se apaga, cambio de app, fallo de vídeo y cierres.
// Lo inserta tools/web/build_web.py en la página exportada; autoload/web_shell.gd habla con window.Velo.
(() => {
	const read = (key) => { try { return JSON.parse(localStorage.getItem(key)); } catch (e) { return null; } };
	const write = (key, value) => { try { value === null ? localStorage.removeItem(key) : localStorage.setItem(key, JSON.stringify(value)); } catch (e) { /* modo privado */ } };
	const standalone = matchMedia('(display-mode: standalone), (display-mode: fullscreen)').matches || navigator.standalone === true;
	const touch = navigator.maxTouchPoints > 0;
	// Las pantallas de densidad 3 pintan más del doble de píxeles y con arte pixel no se nota: el lienzo no pasa de 2.
	// Se lee siempre la densidad real, que cambia al hacer zoom o al mover la ventana a otra pantalla.
	const real = Object.getOwnPropertyDescriptor(window, 'devicePixelRatio') || Object.getOwnPropertyDescriptor(Window.prototype, 'devicePixelRatio');
	if (real && real.get && real.configurable) {
		Object.defineProperty(window, 'devicePixelRatio', { configurable: true, enumerable: true, get: () => Math.min(real.get.call(window) || 1, 2) });
	}
	// Los pone build_web.py: { archivo: huella }.
	const STAMPS = /*HUELLAS*/{};
	const load = window.fetch.bind(window);
	window.fetch = (what, options) => load(STAMPS[what] ? what + '?v=' + STAMPS[what] : what, options);
	const Velo = window.Velo = { playing: false, back: null, hide: null, last: '', keepWindowed: false };
	let lock = null;

	// ¿Cómo acabó la vez anterior? «viva» solo sigue guardado si la página murió de golpe.
	const alive = read('velo.viva');
	const closing = read('velo.cierre');
	if (closing && Date.now() - closing.at < 60000) Velo.last = closing.why;
	else if (alive === 'jugando') Velo.last = 'sistema';
	write('velo.viva', null);
	write('velo.cierre', null);
	Velo.keep = (key, text) => { try { localStorage.setItem(key, text); } catch (e) { /* modo privado o sin espacio */ } };
	Velo.kept = (key) => { try { return localStorage.getItem(key) || ''; } catch (e) { return ''; } };
	// ?jefe=coloso: probar un jefe a solas (véase BossTrial).
	Velo.trial = () => new URLSearchParams(location.search).get('jefe') || '';
	Velo.room = () => { const room = read('velo.sala'); return JSON.stringify(room && Date.now() - room.at < 600000 ? room : {}); };
	Velo.resume = sessionStorage.getItem('velo.volver') === '1';
	sessionStorage.removeItem('velo.volver');

	// Muesca, esquinas y barra de inicio: lo que dice env(), en partes de la ventana (izquierda, arriba, derecha, abajo).
	let probe = null;
	Velo.safe = () => {
		if (!probe) {
			if (!document.body) return '0,0,0,0';
			probe = document.createElement('div');
			probe.style.cssText = 'position:fixed;inset:0;visibility:hidden;pointer-events:none;padding:env(safe-area-inset-top,0px) env(safe-area-inset-right,0px) env(safe-area-inset-bottom,0px) env(safe-area-inset-left,0px)';
			document.body.appendChild(probe);
		}
		const edge = getComputedStyle(probe), wide = innerWidth || 1, tall = innerHeight || 1;
		return [parseFloat(edge.paddingLeft) / wide, parseFloat(edge.paddingTop) / tall, parseFloat(edge.paddingRight) / wide, parseFloat(edge.paddingBottom) / tall].map((n) => (n || 0).toFixed(4)).join(',');
	};

	const wake = async () => {
		try { if (Velo.playing && document.visibilityState === 'visible' && navigator.wakeLock) lock = await navigator.wakeLock.request('screen'); } catch (e) { /* sin batería o sin permiso */ }
	};
	Velo.setPlaying = (playing, code, host) => {
		if (playing && !Velo.playing) history.pushState({ velo: 1 }, '');
		Velo.playing = playing;
		write('velo.viva', playing ? 'jugando' : null);
		write('velo.sala', playing && code ? { code, host, at: Date.now() } : null);
		if (playing) wake(); else if (lock) { lock.release(); lock = null; }
	};
	Velo.touchRoom = () => { const room = read('velo.sala'); if (room) { room.at = Date.now(); write('velo.sala', room); } };

	// Vuelve a cargar y reanuda; si falla muchas veces seguidas se detiene para no entrar en bucle.
	Velo.recover = (why) => {
		if (Velo.recovering) return;
		Velo.recovering = true;
		write('velo.viva', null);
		write('velo.cierre', { why, at: Date.now() });
		const times = JSON.parse(sessionStorage.getItem('velo.fallos') || '[]').filter((t) => Date.now() - t < 90000);
		times.push(Date.now());
		sessionStorage.setItem('velo.fallos', JSON.stringify(times));
		if (Velo.playing && times.length < 3) sessionStorage.setItem('velo.volver', '1');
		Velo.playing = false;
		if (times.length < 4) setTimeout(() => location.reload(), 400);
		else document.body.innerHTML = '<p style="color:#efe6ff;font:18px sans-serif;text-align:center;margin-top:30vh">Este dispositivo se quedó sin memoria.<br>Cierra otras apps y vuelve a abrir el juego. Tu progreso está guardado.</p>';
	};
	addEventListener('webglcontextlost', (event) => { event.preventDefault(); event.stopImmediatePropagation(); Velo.recover('video'); }, true);
	const fatal = (error) => { const text = String((error && error.message) || error); if (error instanceof WebAssembly.RuntimeError || /out of memory|Aborted\(/i.test(text)) Velo.recover('motor'); };
	addEventListener('error', (event) => fatal(event.error || event.message));
	addEventListener('unhandledrejection', (event) => fatal(event.reason));

	// «Atrás» abre la pausa en vez de salir; cerrar la pestaña pide confirmación.
	addEventListener('popstate', () => { if (Velo.playing) { history.pushState({ velo: 1 }, ''); if (Velo.back) Velo.back(); } });
	addEventListener('beforeunload', (event) => { if (Velo.playing) { event.preventDefault(); event.returnValue = ''; } });
	addEventListener('pagehide', () => { if (Velo.hide) Velo.hide(); write('velo.viva', null); });
	document.addEventListener('visibilitychange', () => {
		const hidden = document.visibilityState === 'hidden';
		if (Velo.playing) write('velo.viva', hidden ? 'oculta' : 'jugando');
		if (hidden && Velo.hide) Velo.hide(); else wake();
	});
	// Los bordes son del gesto «atrás» del sistema: que no empiece ahí.
	addEventListener('touchstart', (event) => { const x = event.touches[0].clientX; if (Velo.playing && event.cancelable && (x < 32 || x > innerWidth - 32)) event.preventDefault(); }, { passive: false, capture: true });

	Velo.fullscreen = async () => {
		const page = document.documentElement;
		if (!page.requestFullscreen || document.fullscreenElement) return;
		try { await page.requestFullscreen({ navigationUI: 'hide' }); await screen.orientation.lock('landscape'); } catch (e) { /* iPhone: no existe */ }
	};
	addEventListener('pointerup', () => { if (touch && !standalone && Velo.playing && !Velo.keepWindowed) Velo.fullscreen(); }, true);
	// Quien sale de pantalla completa a propósito no quiere que se la vuelvan a poner.
	document.addEventListener('fullscreenchange', () => { if (!document.fullscreenElement && document.visibilityState === 'visible') Velo.keepWindowed = true; });

	// Mientras el anfitrión manda el código por WhatsApp el juego está parado: la página sigue avisando al servidor de salas.
	const Socket = window.WebSocket, lines = new Set();
	window.WebSocket = class extends Socket {
		constructor(...args) { super(...args); if (String(args[0]).includes('/peerjs?')) { lines.add(this); this.addEventListener('close', () => lines.delete(this)); } }
	};
	setInterval(() => { if (document.visibilityState === 'hidden') for (const line of lines) if (line.readyState === 1) line.send('{"type":"HEARTBEAT"}'); }, 10000);

	Velo.whatsapp = (code) => {
		const url = location.origin + location.pathname + '?sala=' + code;
		window.open('https://wa.me/?text=' + encodeURIComponent('Entra en mi sala de Velo de Éter. Código: ' + code + '\n' + url), '_blank', 'noopener');
	};
	Velo.copy = async (text) => { try { await navigator.clipboard.writeText(text); } catch (e) { prompt('Copia esto:', text); } };
	Velo.invite = async (code) => {
		const url = location.origin + location.pathname + '?sala=' + code;
		try {
			if (touch && navigator.share) { await navigator.share({ title: 'Velo de Éter', text: 'Entra en mi sala ' + code, url }); return; }
		} catch (e) { if (e.name === 'AbortError') return; }
		try { await navigator.clipboard.writeText(url); } catch (e) { prompt('Copia este enlace:', url); }
	};
	// ¿Hay una versión más nueva que esta página? En plena partida no se toca nada.
	let looked = Date.now();
	const refresh = async () => {
		looked = Date.now();
		try {
			const text = await (await load(location.pathname, { cache: 'no-cache' })).text();
			const mine = STAMPS['index.pck'];
			if (Velo.playing || !text.includes('index.pck') || text.includes(mine) || sessionStorage.getItem('velo.vieja') === mine) return;
			sessionStorage.setItem('velo.vieja', mine);
			location.reload();
		} catch (e) { /* sin red */ }
	};
	document.addEventListener('visibilitychange', () => { if (document.visibilityState === 'visible' && !Velo.playing && Date.now() - looked > 60000) refresh(); });
	if (navigator.serviceWorker) navigator.serviceWorker.addEventListener('message', (event) => {
		if (event.data === 'velo.version' && event.ports[0]) { event.ports[0].postMessage('ok'); refresh(); }
	});
	// La música suena en un <audio> que lee a trozos: descomprimida dentro del motor ocupaba 25 MB por pista.
	let audio = null, element = null, gain = null, volume = 1, track = '', swap = 0, heard = '', turning = false;
	// Por dónde iba cada pista: al acabar un combate la exploración sigue donde estaba. Las de jefe empiezan siempre de cero.
	const spots = {};
	// iPhone: con el interruptor de silencio, Safari callaba los efectos y dejaba la música. Así van juntos.
	try { if (navigator.audioSession) navigator.audioSession.type = 'playback'; } catch { /* navegador sin esta opción */ }
	const sound = () => {
		if (!track || document.visibilityState === 'hidden') return;
		if (audio.state !== 'running') audio.resume().catch(() => {});
		if (element.paused) element.play().catch(() => { /* falta el primer toque: se reintenta ahí */ });
	};
	const fade = (value, seconds) => { const now = audio.currentTime; gain.gain.cancelScheduledValues(now); gain.gain.setValueAtTime(gain.gain.value, now); gain.gain.linearRampToValueAtTime(value, now + seconds); };
	// El único canal de sonido de la página: lo usan la música y los efectos del motor.
	let output = null;
	Velo.sound = () => output ??= new (window.AudioContext || window.webkitAudioContext)({ latencyHint: 'balanced' });
	// Safari solo deja empezar (o volver tras una llamada) dentro de un toque de verdad.
	const wakeSound = () => { if (output && output.state !== 'running') output.resume().catch(() => {}); };
	for (const kind of ['pointerup', 'touchend', 'click', 'keydown']) addEventListener(kind, wakeSound, true);
	Velo.music = (name) => {
		if (name === track) return;
		const first = track === '';
		track = name;
		if (!audio) {
			audio = Velo.sound();
			element = new Audio();
			element.loop = true;
			// La nueva sube cuando de verdad empieza a sonar, con la anterior ya en silencio.
			element.addEventListener('playing', () => { if (!turning || heard !== track) return; turning = false; fade(volume, 0.8); });
			gain = audio.createGain();
			gain.gain.value = 0;
			audio.createMediaElementSource(element).connect(gain).connect(audio.destination);
		}
		turning = true;
		fade(0, 0.4);
		clearTimeout(swap);
		swap = setTimeout(() => {
			element.pause();
			if (heard) spots[heard] = element.currentTime;
			heard = track;
			if (!track) return;
			const from = track === 'victory' || track.startsWith('boss_') ? 0 : spots[track] || 0;
			element.src = 'index.' + track + '.mp3';
			if (from > 0) element.addEventListener('loadedmetadata', () => { if (heard === name) element.currentTime = from; }, { once: true });
			sound();
		}, first ? 0 : 450);
	};
	Velo.musicVolume = (value) => { volume = value * 0.8; if (audio && !turning) fade(volume, 0.1); };
	for (const kind of ['pointerup', 'touchend', 'keydown']) addEventListener(kind, () => { if (audio && element.src) sound(); }, true);
	document.addEventListener('visibilitychange', () => { if (!audio || !element.src) return; if (document.visibilityState === 'hidden') element.pause(); else sound(); });

	Velo.random = () => Array.from(crypto.getRandomValues(new Uint8Array(16)), (n) => n.toString(16).padStart(2, '0')).join('');
	// Escribir: un campo de verdad arriba de la página. El teclado se abre encima del juego sin cambiar su tamaño.
	const meta = document.querySelector('meta[name=viewport]');
	if (meta && !/interactive-widget/.test(meta.content)) meta.content += ', interactive-widget=overlays-content';
	Velo.ask = (title, text, limit, secret, done) => {
		if (Velo.asking) return;
		Velo.asking = true;
		const box = document.createElement('div');
		box.className = 'velo-ask';
		box.innerHTML = '<form><label></label><div><input enterkeyhint="send" autocomplete="off" autocapitalize="sentences"><button type="submit">✓</button><button type="button">✕</button></div></form>';
		const form = box.firstChild, input = form.querySelector('input');
		form.querySelector('label').textContent = title;
		if (secret) input.type = 'password';
		input.maxLength = limit;
		input.value = text;
		const end = (value) => { if (!Velo.asking) return; Velo.asking = false; input.blur(); box.remove(); scrollTo(0, 0); const canvas = document.querySelector('canvas'); if (canvas) canvas.focus({ preventScroll: true }); done(value); };
		form.onsubmit = (event) => { event.preventDefault(); end(input.value); };
		form.querySelector('button[type=button]').onclick = () => end(null);
		box.onpointerdown = (event) => { if (event.target === box) end(null); };
		for (const kind of ['keydown', 'keyup', 'keypress', 'touchstart', 'touchmove', 'touchend', 'pointerdown', 'pointerup', 'mousedown', 'mouseup']) box.addEventListener(kind, (event) => event.stopPropagation());
		document.body.appendChild(box);
		input.focus({ preventScroll: true });
		input.select();
	};

	const style = document.createElement('style');
	style.textContent = 'html,body{overscroll-behavior:none;touch-action:none;position:fixed;inset:0;overflow:hidden;-webkit-user-select:none;user-select:none;-webkit-touch-callout:none}'
		+ '.velo-ask{position:fixed;inset:0;z-index:99;background:#120e1e99;display:flex;justify-content:center;align-items:flex-start;padding:max(8px,env(safe-area-inset-top)) 12px;touch-action:auto}'
		+ '.velo-ask form{width:min(560px,94vw);background:#1c1830;border:3px solid #c79a4b;outline:3px solid #120e1e;box-shadow:inset 0 0 0 3px #4a3f70;padding:10px 12px;box-sizing:border-box;font:700 14px ui-monospace,monospace;color:#f3d9a0}'
		+ '.velo-ask label{display:block;margin-bottom:6px}.velo-ask div{display:flex;gap:6px}'
		+ '.velo-ask input{flex:1;min-width:0;font:16px ui-monospace,monospace;color:#efe6ff;background:#120e1e;border:2px solid #4a3f70;border-radius:0;padding:8px;-webkit-user-select:text;user-select:text;outline:none}'
		+ '.velo-ask button{font:700 18px monospace;min-width:46px;color:#efe6ff;background:#3a3160;border:2px solid #8a7cc0;border-radius:0}.velo-ask button[type=submit]{color:#8df0a0}';
	document.head.appendChild(style);
})();
