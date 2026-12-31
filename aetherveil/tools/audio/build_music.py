"""Prepara la música de combate y de jefes: quita silencios, une el final con el principio para que se repita sin corte,
iguala el volumen y la guarda dos veces: OGG para escritorio (assets/music) y MP3 para la web (tools/web/music).

    python3 tools/audio/build_music.py CARPETA      # CARPETA: los originales, con los nombres de TRACKS

Todos son CC0, de https://opengameart.org/content/<página>. Hace falta ffmpeg con libmp3lame y libvorbis.
"""
import subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
JOIN = 1.5  # segundos en los que el final se funde con el principio
QUIET = "silenceremove=start_periods=1:start_threshold=-45dB"
BOSS, FIGHT = -15.0, -16.5  # volumen (LUFS); la música tranquila está en -18
# pista: original, volumen, ¿hay que unir los extremos?, página
TRACKS = {
    "boss_grove": ("pursuit.wav", BOSS, False, "determined-pursuit-epic-orchestra-loop"),
    "boss_cinder": ("dragon.wav", BOSS, True, "the-fire-dragon"),
    "boss_dunes": ("qazi.wav", BOSS, True, "qazijamjam-orchestral-battle-theme"),
    "boss_sunken": ("final.ogg", BOSS, True, "the-final-battle"),
    "boss_quartz": ("juhani.wav", BOSS, False, "boss-battle-music"),
    "fight_grove": ("theme_a.mp3", FIGHT, True, "battle-theme-a"),
    "fight_cinder": ("call.wav", FIGHT, True, "call-to-war"),
    "fight_dunes": ("tobattle.wav", FIGHT, True, "to-battle"),
    "fight_sunken": ("eye.mp3", FIGHT, True, "eye-of-the-storm-0"),
    "fight_quartz": ("battle0.mp3", FIGHT, True, "battle-theme-0"),
}


def run(*args: str) -> str:
    done = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-y", *args], capture_output=True, text=True)
    if done.returncode:
        raise SystemExit(done.stderr[-800:])
    return done.stderr


def build(name: str, source: Path, loud: float, join: bool, work: Path) -> str:
    plain = work / f"{name}.wav"
    run("-i", str(source), "-af", "aresample=44100" + (f",{QUIET},areverse,{QUIET},areverse" if join else ""), "-ac", "2", str(plain))
    if join:
        whole = work / f"{name}_entera.wav"
        plain.replace(whole)
        run("-ss", str(JOIN), "-i", str(whole), "-t", str(JOIN), "-i", str(whole), "-filter_complex", f"[0][1]acrossfade=d={JOIN}:c1=qsin:c2=qsin", str(plain))
    report = run("-i", str(plain), "-af", "loudnorm=print_format=summary", "-f", "null", "-")
    now = float(next(line for line in report.splitlines() if "Input Integrated" in line).split()[2])
    level = f"volume={loud - now:.2f}dB,alimiter=limit=0.93:level=false"
    run("-i", str(plain), "-af", level, "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "2.5", str(ROOT / f"assets/music/{name}.ogg"))
    run("-i", str(plain), "-af", level, "-map_metadata", "-1", "-c:a", "libmp3lame", "-b:a", "112k", str(ROOT / f"tools/web/music/{name}.mp3"))
    return f"{name}: {now:.1f} -> {loud} LUFS"


if __name__ == "__main__":
    folder = Path(sys.argv[1])
    work = folder / "listas"
    work.mkdir(exist_ok=True)
    with ThreadPoolExecutor(4) as pool:
        for line in pool.map(lambda item: build(item[0], folder / item[1][0], item[1][1], item[1][2], work), TRACKS.items()):
            print(line)
