#!/usr/bin/env python3
"""Crea el sonido del juego con ElevenLabs a partir de catalog.py: efectos, fondos, voces y música.

    python3 tools/audio/build_audio.py CARPETA [nombre…] [--redo]

CARPETA guarda lo que llega de ElevenLabs: solo se pide (y se paga) lo que falte ahí. Con nombres, solo esos; con --redo, se piden otra vez.
La clave la pone la red del entorno; fuera de él, en la variable ELEVENLABS_API_KEY. Hace falta ffmpeg (libvorbis, libmp3lame) y numpy.
"""
import json, os, re, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import numpy as np
from catalog import ACTING, AMBIENCES, END, LOOP, MUSIC, SOUNDS, VOICES, WHO

ROOT = Path(__file__).resolve().parents[2]
API = "https://api.elevenlabs.io/v1/"
RATE = 44100


def ask(path: str, body: dict, target: Path) -> None:
    key = ["-H", "xi-api-key: " + os.environ["ELEVENLABS_API_KEY"]] if "ELEVENLABS_API_KEY" in os.environ else []
    part = target.with_suffix(".part")
    for attempt in range(6):
        done = subprocess.run(["curl", "-s", "-m", "280", "-w", "%{http_code}", "-X", "POST", "-H", "Content-Type: application/json", *key,
            "-d", json.dumps(body), "-o", str(part), f"{API}{path}?output_format=mp3_44100_128"], capture_output=True, text=True)
        if done.stdout == "200" and part.stat().st_size > 1500:
            part.rename(target)
            return
        if done.stdout not in ("429", "500", "502", "503", "000"):
            break
        time.sleep(3 + attempt * 4)
    raise RuntimeError(f"{target.stem}: {done.stdout} {part.read_text(errors='replace')[:300] if part.exists() else ''}")


def read(path: Path, channels: int = 1, effect: str = "anull") -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-af", effect, "-ac", str(channels), "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, channels).copy()


def loud(a: np.ndarray, window: float = 0.05) -> np.ndarray:
    """Volumen de cada tramo de `window` segundos, en dB."""
    size = max(1, int(RATE * window))
    count = max(1, len(a) // size)
    return 10 * np.log10((a[: count * size].reshape(count, -1) ** 2).mean(1) + 1e-12)


def write(a: np.ndarray, target: Path, *codec: str) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", str(a.shape[1]), "-i", "-", "-map_metadata", "-1", *codec, str(target)], input=a.astype(np.float32).tobytes(), check=True)


def level(a: np.ndarray, db: float, now: float) -> np.ndarray:
    a = a * 10 ** ((db - now) / 20)
    return np.tanh(a / 0.94) * 0.94 if np.abs(a).max() > 0.94 else a


def trim(a: np.ndarray, longest: float) -> np.ndarray:
    """Empieza en el golpe y acaba al apagarse: un sonido que llega tarde se nota en el combate."""
    fine = loud(a, 0.005)
    on = np.flatnonzero(fine > fine.max() - 30)
    start, step = max(0, on[0] - 1), int(RATE * 0.005)
    end = np.flatnonzero(fine > fine.max() - 48)[-1] + 4
    a = a[start * step : min(end * step, start * step + int(longest * RATE))].copy()
    fade = min(len(a) // 3, int(RATE * 0.12))
    a[-fade:] *= np.linspace(1, 0, fade)[:, None] ** 1.5
    a[:44] *= np.linspace(0, 1, 44)[:, None]
    return a


def carry(a: np.ndarray, db: float, lost: float) -> np.ndarray:
    """Deja el sonido a `db` cuidando que el parlante de un celular, sordo por debajo de 500 Hz, lo dé como mucho `lost` dB más bajo.

    Primero realza lo que ya tiene ahí; si no alcanza, añade armónicos de sus graves: el oído reconstruye el golpe a partir de ellos."""
    freq = np.fft.rfftfreq(len(a), 1 / RATE)[:, None]
    high = 1 / np.sqrt(1 + (500 / np.maximum(freq, 1)) ** 8)
    phone = lambda x: np.fft.irfft(np.fft.rfft(x, axis=0) * high, len(x), axis=0)
    a = level(a, db, loud(a).max())
    clear, rough = phone(a), phone(np.tanh(a / (np.abs(a).max() + 1e-9) * 6) * np.abs(a))
    for _ in range(3):
        need = db - lost - loud(phone(a)).max()
        if need <= 0.3:
            break
        boost = min(need, 9.0)
        a = a + clear * (10 ** (boost / 20) - 1)
        need = db - lost - loud(phone(a)).max()
        if need > 0.3:
            a = a + rough * (10 ** ((db - lost) / 20) - 10 ** (loud(phone(a)).max() / 20)) / 10 ** (loud(rough).max() / 20)
        a = level(a, db, loud(a).max())
    return a


def join(a: np.ndarray, seconds: float) -> np.ndarray:
    """Funde el final con el principio: al repetirse no hay corte."""
    n = int(seconds * RATE)
    t = np.linspace(0, np.pi / 2, n)[:, None]
    head = a[:n] * np.sin(t) + a[-n:] * np.cos(t)
    return np.concatenate([head, a[n:-n]])


def sound(name: str, raw: Path, file: str, seconds: float, db: float) -> None:
    a = trim(read(raw), seconds + 0.6)
    write(carry(a, db, 5.0), ROOT / f"assets/sfx/{file}.ogg", "-c:a", "libvorbis", "-q:a", "2")


def ambience(name: str, raw: Path) -> None:
    a = join(read(raw), 1.0)
    write(level(a, AMBIENCES[name][0], 10 * np.log10((a**2).mean() + 1e-12)), ROOT / f"assets/ambience/{name}.ogg", "-c:a", "libvorbis", "-q:a", "1", "-ar", "32000")


# Nadie espera callado en mitad de una pelea: las pausas largas se recortan.
BRISK = "silenceremove=start_periods=1:start_threshold=-42dB:stop_periods=-1:stop_duration=0.32:stop_threshold=-42dB"


# Parte de la voz de un jefe que suena en el pecho (60 a 250 Hz). Según lo que dice: cuánto cambia el tono y cuánto raspa. Un grito sube solo;
# quien muere apenas tiene voz, y si se la raspa no se le entiende.
CHEST = 0.42
MOOD = {"rage": (0.9, 0.2), "fall": (1.1, 0.06)}


def giant(raw: Path, pitch: float, rough: float) -> np.ndarray:
    """La voz de algo enorme: más grave y lenta, con una octava por debajo y un gruñido que la raspa."""
    body = read(raw, 1, f"{BRISK},asetrate={RATE * pitch},aresample={RATE},atempo={0.98 / pitch:.4f}")
    under = read(raw, 1, f"{BRISK},asetrate={RATE * pitch / 2},aresample={RATE},atempo=2.0,atempo={0.98 / pitch:.4f},lowpass=f=420")
    size = min(len(body), len(under))
    body, under = body[:size], under[:size]
    t = np.arange(size)[:, None] / RATE
    growl = np.tanh(body / (np.abs(body).max() + 1e-9) * 3.5) * np.abs(body).max() * (0.5 + 0.5 * np.sin(2 * np.pi * (31 * t + 0.8 * np.sin(2 * np.pi * 5.3 * t))))
    # Pecho: si la toma salió fina (un grito, un susurro), la capa de abajo sube hasta que pese.
    freq = np.fft.rfftfreq(size, 1 / RATE)
    chest = lambda x: (lambda power: power[(freq > 60) & (freq < 250)].sum() / (power.sum() + 1e-9))(np.abs(np.fft.rfft(x[:, 0])) ** 2)
    low = np.fft.irfft(np.fft.rfft(body + under, axis=0) * (1 / (1 + (freq / 220) ** 6))[:, None], size, axis=0)
    a = body + under * 0.9 + growl * rough
    for _ in range(12):
        if chest(a) >= CHEST:
            break
        a = a + low * 0.25
    return a


def hall(a: np.ndarray, seconds: float = 1.7, wet: float = 0.3) -> np.ndarray:
    """El eco de una sala enorme: llega un instante después y sin brillo, para que no tape las palabras."""
    size = int(seconds * RATE)
    tail = np.random.default_rng(7).standard_normal(size) * np.exp(-6.9 * np.arange(size) / size)
    tail = np.convolve(tail, np.hanning(24) / np.hanning(24).sum(), "same") * (np.arange(size) > 0.045 * RATE)
    length = len(a) + size
    room = np.fft.irfft(np.fft.rfft(a[:, 0], length) * np.fft.rfft(tail, length), length)[:, None]
    dry = np.pad(a, ((0, size), (0, 0)))
    return dry + room * wet * np.sqrt((a**2).mean() / ((room[: len(a)] ** 2).mean() + 1e-12))


def voice(name: str, who: str, raw: Path) -> None:
    _, pitch, room = VOICES[who]
    if room == "giant":
        plain = raw.with_suffix(".wav")
        how = name.split("_")[-1]
        write(giant(raw, pitch * MOOD.get(how, (1.0, 0.22))[0], MOOD.get(how, (1.0, 0.22))[1]), plain)
        a = trim(read(plain, 1, "bass=g=3:f=130,equalizer=f=2600:t=o:w=1.6:g=5"), 14.0)
        plain.unlink()
    else:
        effect = f"{BRISK},asetrate={RATE * pitch},aresample={RATE},atempo={1 / pitch * (0.96 if room else 1.0):.4f}"
        a = trim(read(raw, 1, effect + (",apad=pad_dur=1.2,aecho=0.85:0.8:70|140|260|420:0.35|0.26|0.18|0.1" if room else "")), 14.0)
    # Compresión: las sílabas flojas también se entienden con la batalla de fondo.
    size = int(RATE * 0.03)
    flow = np.convolve(np.abs(a[:, 0]), np.ones(size) / size, "same") + 1e-4
    a *= (np.maximum(flow / flow.max(), 0.05) ** -0.45)[:, None]
    if room == "giant":
        a = hall(a)
    write(carry(a, -9.0, 4.0), ROOT / f"assets/voice/{name}.ogg", "-c:a", "libvorbis", "-q:a", "2")


def song(name: str, raw: Path) -> None:
    _, target, _ = MUSIC[name]
    a = read(raw, 2)
    # Fuera la entrada y la salida flojas: solo queda el tramo con fuerza, y su final se funde con el principio.
    if name != "victory":
        flow = loud(a.mean(1, keepdims=True), 1.0)
        full = np.flatnonzero(flow > np.median(flow) - 7)
        a = join(a[full[0] * RATE : (full[-1] + 1) * RATE], 2.0)
    plain = raw.with_suffix(".wav")
    write(a, plain)
    report = subprocess.run(["ffmpeg", "-hide_banner", "-i", str(plain), "-af", "loudnorm=print_format=summary", "-f", "null", "-"], capture_output=True, text=True).stderr
    now = float(re.search(r"Input Integrated:\s+(-?[\d.]+)", report)[1])
    a = level(a, target, now)
    write(a, ROOT / f"assets/music/{name}.ogg", "-c:a", "libvorbis", "-q:a", "2.5")
    write(a, ROOT / f"tools/web/music/{name}.mp3", "-c:a", "libmp3lame", "-b:a", "112k")
    plain.unlink()


def lines() -> dict:
    """id -> (quién, texto): lo que dicen, leído del propio juego."""
    out = {}
    for name, text in re.findall(r'&"(\w+)": "([^"]+)"', (ROOT / "core/voice_lines.gd").read_text()):
        out[name] = (name.split("_")[1], text)
    read_text = lambda path: (ROOT / path).read_text()
    for name, who, text in re.findall(r'"id": &"(\w+)", "who": "(\w+)".*?"text": "([^"]+)"', read_text("progression/story.gd")):
        out[f"story_{name}"] = (WHO[who], text)
    for name, who, text in re.findall(r'"id": &"(\w+)", "who": "[^"]+", "voice": "(\w+)".*?"text": "([^"]+)"', read_text("lore/memories.gd")):
        out[f"mem_{name}"] = (who, text)
    for name, text in re.findall(r'"id": &"(talk_\w+)".*?"text": "([^"]+)"', read_text("lore/hub_talk.gd")):
        out[name] = (name.split("_")[1], text)
    for name, body in re.findall(r'&"(\w+)": \{ "title".*?"lines": \[\n(.*?)\n\t\] \}', read_text("lore/scenes.gd"), re.S):
        for i, (who, text) in enumerate(re.findall(r'\["(\w+)", "([^"]+)"\]', body), 1):
            out[f"scene_{name}_{i}"] = (WHO[who], text)
    voice_of_rifts = re.findall(r'^\t"([^"]+)",$', read_text("lore/lore.gd").split("const VOICE")[1], re.M)
    for race in ("mycelid", "cinderforged", "galid", "noctalid"):
        for i, text in enumerate(voice_of_rifts, 1):
            out[f"voice_{race}_{i}"] = (f"self_{race}", text)
    return out


def jobs() -> list:
    out = []
    for name, (seconds, db, text, *takes) in SOUNDS.items():
        for take in range(1, (takes[0] if takes else 1) + 1):
            file = f"{name}_{take}" if takes else name
            body = {"text": text + END, "duration_seconds": max(0.5, seconds), "prompt_influence": 0.45, "model_id": "eleven_text_to_sound_v2"}
            out.append((name, file, "sound-generation", body, lambda raw, n=name, f=file, s=seconds, d=db: sound(n, raw, f, s, d)))
    for name, (_, text) in AMBIENCES.items():
        body = {"text": text + ", seamless loop, no music, no voice", "duration_seconds": 14, "prompt_influence": 0.4, "loop": True, "model_id": "eleven_text_to_sound_v2"}
        out.append((name, f"amb_{name}", "sound-generation", body, lambda raw, n=name: ambience(n, raw)))
    for name, (who, text) in lines().items():
        fierce = VOICES[who][2] or name.startswith("ult_")
        acting = ACTING.get(name.split("_")[-1] if name.startswith("boss_") else "ult" if name.startswith("ult_") else who.split("_")[0], "")
        body = {"text": f"{acting} {text}".strip(), "model_id": "eleven_v4", "language_code": "es", "voice_settings": {"stability": 0.35 if fierce else 0.5, "similarity_boost": 0.75}}
        out.append((name, f"voz_{name}", f"text-to-speech/{VOICES[who][0]}", body, lambda raw, n=name, w=who: voice(n, w, raw)))
    for name, (seconds, _, text) in MUSIC.items():
        body = {"prompt": text + ("" if name == "victory" else LOOP), "music_length_ms": seconds * 1000, "force_instrumental": True}
        out.append((name, f"mus_{name}", "music", body, lambda raw, n=name: song(n, raw)))
    return out


def main() -> None:
    words = [word for word in sys.argv[2:] if not word.startswith("--")]
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    todo = [job for job in jobs() if not words or job[0] in words or job[1] in words]

    def make(job: tuple) -> str:
        _, file, path, body, finish = job
        raw = folder / f"{file}.mp3"
        try:
            if "--redo" in sys.argv or not raw.exists():
                ask(path, body, raw)
            finish(raw)
            return ""
        except Exception as problem:  # uno que falla no detiene a los demás: se vuelve a lanzar
            return f"{file}: {problem}"

    with ThreadPoolExecutor(4) as pool:
        bad = [line for line in pool.map(make, todo) if line]
    print(f"{len(todo) - len(bad)} de {len(todo)} listos", *bad, sep="\n")
    sys.exit(bool(bad))


if __name__ == "__main__":
    main()
