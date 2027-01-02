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
# Las pistas que ya no existen no se quedan publicadas, ni aquí ni en velo/.
for folder in (OUT, ROOT.parent / "velo"):
    for old in [*folder.glob("index.*.mp3"), *folder.glob("*.import")]:
        old.unlink()
result = subprocess.run([options.godot, "--headless", "--path", ROOT, "--export-release", "Web", OUT / "index.html"], capture_output=True, text=True)
if result.returncode or "ERROR" in result.stderr:
    print(result.stderr[-3000:])
    if result.returncode:
        sys.exit(1)

page = OUT / "index.html"
# Lo que se ve al pasar el enlace por un chat.
SITE = "https://esguerra1.github.io/oliver/velo/"
WHAT = "Nueve guardianes sujetan la herida del Velo. Libéralos con hasta tres amigos. Gratis, en el navegador."
SHARE = "".join(f'<meta {key}="{name}" content="{value}">' for key, name, value in (
    ("name", "description", WHAT), ("property", "og:type", "website"), ("property", "og:title", "Velo de Éter"), ("property", "og:description", WHAT),
    ("property", "og:url", SITE), ("property", "og:image", SITE + "portada.jpg"), ("name", "twitter:card", "summary_large_image")))
shutil.copy2(ROOT / "tools/web/portada.jpg", OUT / "portada.jpg")
# Pantalla entera también con muesca: los márgenes seguros los pone el juego (SafeArea).
PAGE = (swap(swap(page.read_text(), "initial-scale=1.0", "initial-scale=1.0, viewport-fit=cover"), "</head>", SHARE + "".join("<script>\n" + (ROOT / "tools/web" / name).read_text() + "</script>\n" for name in ("velo.js", "CloudSaveManager.js")) + "</head>"))

# El motor duplica el audio entero cada vez que suena y crea un procesador por sonido: en un celular, la pestaña acababa
# muriendo por memoria. Los búferes se pueden compartir y nadie pregunta por la posición de reproducción.
engine = OUT / "index.js"
code = engine.read_text()
code = swap(code, "getAudioBuffer(){return this._duplicateAudioBuffer()}", "getAudioBuffer(){return this._audioBuffer}")
# Tampoco se espera a cargar ese procesador: si Safari no lo cargaba, ningún efecto llegaba a sonar.
code = swap(code, "async connectPositionWorklet(start){await GodotAudio.audioPositionWorkletPromise;if(this.isCanceled){return}this._source.connect(this.getPositionWorklet());if(start)", "async connectPositionWorklet(start){if(start)")
code = swap(code, "GodotAudio.audioPositionWorkletPromise=ctx.audioWorklet.addModule(path);", "")
# Efectos y música salen por el mismo canal (velo.js), a la frecuencia del aparato: con dos, el iPhone dejaba mudos los efectos.
code = swap(code, "new(window.AudioContext||window.webkitAudioContext)(opts)", "Velo.sound()")
# Un canal nuevo va al final (posición -1). El motor lo ponía delante de la salida general y ningún efecto llegaba al altavoz.
code = swap(code, "if(index!==newBus.getId()){", "if(index>=0&&index!==newBus.getId()){")
# Un compresor suave a la salida: una pelea llena no satura.
code = swap(code, "if(this.getId()==0){this.getOutputNode().connect(GodotAudio.ctx.destination)", "if(this.getId()==0){const press=GodotAudio.ctx.createDynamicsCompressor();press.threshold.value=-12;press.knee.value=12;press.ratio.value=3;press.attack.value=.004;press.release.value=.15;this.getOutputNode().connect(press).connect(GodotAudio.ctx.destination)")
# Cada sonido descomprimido se quedaba en memoria para siempre. Con tope: al pasarlo se sueltan los que hace más que no suenan;
# si vuelven a hacer falta, el motor ve que no están y los prepara otra vez.
code = swap(code, "GodotAudio.samples.set(params.id,sample);return sample}", """GodotAudio.samples.set(params.id,sample);const all=GodotAudio.samples;let total=0;for(const one of all.values())total+=one._audioBuffer?one._audioBuffer.length*8:0;if(total>48e6){const used=new Set;for(const node of GodotAudio.sampleNodes.values())used.add(node.streamObjectId);for(const [id,one] of [...all]){if(total<=36e6)break;if(id===params.id||used.has(id))continue;total-=one._audioBuffer?one._audioBuffer.length*8:0;all.delete(id)}}return sample}""")
code = swap(code, "getSample(){return GodotAudio.Sample.getSample(this.streamObjectId)}", "getSample(){const id=this.streamObjectId,sample=GodotAudio.Sample.getSample(id);GodotAudio.samples.delete(id);GodotAudio.samples.set(id,sample);return sample}")
engine.write_text(code)

# Cada archivo grande se pide con su huella: la página nunca mezcla ni arrastra uno viejo, y el que no cambió no se baja otra vez.
STAMPS = {name: hashlib.sha1((OUT / name).read_bytes()).hexdigest()[:10] for name in ("index.js", "index.pck", "index.wasm")}
PAGE = swap(PAGE, '<script src="index.js">', f'<script src="index.js?v={STAMPS["index.js"]}">')
page.write_text(swap(PAGE, "/*HUELLAS*/{}", json.dumps(STAMPS)))
for song in sorted((ROOT / "tools/web/music").glob("*.mp3")):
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
        if file.suffix == ".import":
            continue
        shutil.copy2(file, target / file.name)
print("listo:", sum(file.stat().st_size for file in OUT.iterdir()) // 1_000_000, "MB")
