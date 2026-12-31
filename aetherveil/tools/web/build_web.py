#!/usr/bin/env python3
"""Exporta el juego para navegador, añade tools/web/velo.js y deja el resultado en ../velo (lo que publica GitHub Pages).

    python3 tools/web/build_web.py --godot /ruta/a/godot [--no-publish]
"""
import argparse, hashlib, json, pathlib, shutil, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "export" / "web"


def swap(text: str, old: str, new: str) -> str:
    if text.count(old) != 1:
        sys.exit(f"La plantilla web cambió: no encuentro {old[:60]!r}")
    return text.replace(old, new)


parser = argparse.ArgumentParser()
parser.add_argument("--godot", default="godot")
parser.add_argument("--no-publish", action="store_true")
options = parser.parse_args()
OUT.mkdir(parents=True, exist_ok=True)
result = subprocess.run([options.godot, "--headless", "--path", ROOT, "--export-release", "Web", OUT / "index.html"], capture_output=True, text=True)
if result.returncode or "ERROR" in result.stderr:
    print(result.stderr[-3000:])
    if result.returncode:
        sys.exit(1)

page = OUT / "index.html"
PAGE = (swap(page.read_text(), "</head>", "".join("<script>\n" + (ROOT / "tools/web" / name).read_text() + "</script>\n" for name in ("velo.js", "CloudSaveManager.js")) + "</head>"))

# El motor duplica el audio entero cada vez que suena y crea un procesador por sonido: en un celular, la pestaña acababa
# muriendo por memoria. Los búferes se pueden compartir y nadie pregunta por la posición de reproducción.
engine = OUT / "index.js"
code = engine.read_text()
code = swap(code, "getAudioBuffer(){return this._duplicateAudioBuffer()}", "getAudioBuffer(){return this._audioBuffer}")
code = swap(code, "if(this.isCanceled){return}this._source.connect(this.getPositionWorklet());if(start)", "if(this.isCanceled){return}if(start)")
engine.write_text(code)

# Cada archivo grande se pide con su huella: la página nunca mezcla ni arrastra uno viejo, y el que no cambió no se baja otra vez.
STAMPS = {name: hashlib.sha1((OUT / name).read_bytes()).hexdigest()[:10] for name in ("index.js", "index.pck", "index.wasm")}
PAGE = swap(PAGE, '<script src="index.js">', f'<script src="index.js?v={STAMPS["index.js"]}">')
page.write_text(swap(PAGE, "/*HUELLAS*/{}", json.dumps(STAMPS)))
for song in (ROOT / "tools/web/music").glob("*.mp3"):
    shutil.copy2(song, OUT / f"index.{song.name}")

worker = OUT / "index.service.worker.js"
text = worker.read_text()
for name, stamp in STAMPS.items():
    text = swap(text, f'"{name}"', f'"{name}?v={stamp}"')
text = swap(text, "cache.addAll(CACHED_FILES)))", "cache.addAll(CACHED_FILES.map((name) => new Request(name, { cache: 'reload' })))).then(() => self.skipWaiting()))")
text = swap(text, """			// Remove old caches.
			return Promise.all(keys.filter((key) => key.startsWith(CACHE_PREFIX) && key !== CACHE_NAME).map((key) => caches.delete(key)));
		}
	)""", """			// Remove old caches.
			const old = keys.filter((key) => key.startsWith(CACHE_PREFIX) && key !== CACHE_NAME);
			return keep(old).then(() => Promise.all(old.map((key) => caches.delete(key)))).then(() => self.clients.claim()).then(() => (old.length > 0 ? announce() : null));
		}
	)""")
# Con internet se abre siempre la última versión; la copia guardada queda para cuando no hay red o tarda demasiado.
text = swap(text, """				if (isNavigate) {
""", """				if (isNavigate) {
					const latest = await newest(event.request.url);
					if (latest) return latest;
					const saved = await cache.match('index.html');
					if (saved) return saved;
""")
text += """
async function newest(url) {
	const stop = new AbortController();
	const timer = setTimeout(() => stop.abort(), 5000);
	try {
		const response = await fetch(url, { cache: 'no-cache', signal: stop.signal });
		return response.ok ? response : null;
	} catch (e) {
		return null;
	} finally {
		clearTimeout(timer);
	}
}

// Lo que no cambió de una versión a otra (el motor, 29 MB) pasa a la copia nueva.
async function keep(old) {
	const cache = await caches.open(CACHE_NAME);
	for (const key of old) for (const name of CACHEABLE_FILES) {
		const found = await (await caches.open(key)).match(name);
		if (found) await cache.put(name, found);
	}
}

// Versión nueva: la página decide cuándo recargar; las antiguas, que no contestan, se recargan solas.
async function announce() {
	const pages = await self.clients.matchAll({ type: 'window' });
	await Promise.all(pages.map((page) => new Promise((resolve) => {
		const channel = new MessageChannel();
		const timer = setTimeout(() => page.navigate(page.url).catch(() => null).then(resolve), 1200);
		channel.port1.onmessage = () => { clearTimeout(timer); resolve(); };
		page.postMessage('velo.version', [channel.port2]);
	})));
}
"""
worker.write_text(text)
if not options.no_publish:
    target = ROOT.parent / "velo"
    target.mkdir(exist_ok=True)
    for file in OUT.iterdir():
        shutil.copy2(file, target / file.name)
print("listo:", sum(file.stat().st_size for file in OUT.iterdir()) // 1_000_000, "MB")
