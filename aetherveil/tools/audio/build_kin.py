"""Sonidos emparentados: hace los de las zonas de la segunda parte a partir de los que ya son del juego (otra altura, otra sala, del revés).
Sirven mientras no haya grabaciones propias: al generar una con build_audio.py, basta con borrar aquí su línea.   python3 tools/audio/build_kin.py"""
import os
import subprocess
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
HALL, CAVE, VAST = 'aecho=.8:.7:90|170:.22|.14', 'lowpass=f=5200,aecho=.8:.75:140|260:.3|.2', 'highpass=f=70,aecho=.8:.7:220|390:.26|.18'
# nuevo: (origen, altura, sala)
MUSIC = dict(
    explore_eclipse=('explore_quartz', .87, HALL), fight_eclipse=('fight_dunes', .91, HALL), boss_eclipse=('boss_dunes', .89, HALL),
    explore_mire=('explore_sunken', .83, CAVE), fight_mire=('fight_sunken', .88, CAVE), boss_mire=('boss_sunken', .87, CAVE),
    explore_peaks=('explore_grove', .80, VAST), fight_peaks=('fight_cinder', .86, VAST), boss_peaks=('boss_cinder', .84, VAST),
    explore_court=('explore_grove', .90, 'areverse,' + HALL), fight_court=('fight_quartz', 1.06, HALL), boss_court=('boss_quartz', 1.07, HALL))
AMBIENCE = dict(eclipse=('dunes', .8, HALL), mire=('sunken', .74, CAVE), peaks=('wind', .86, VAST), court=('hub', .7, 'areverse,' + CAVE))
VOICES = dict(ekkarion=('vulcanor', .86, HALL), naerun=('salt_leviathan', .84, CAVE), morvath=('moss_colossus', .76, VAST), maitehk=('crystal_oracle', 1.12, HALL))
CRIES = dict(dusk_hound=('sapro_beast', 1.15), gnomon_guard=('bronze_guard', .82), dawnless_lamplighter=('ember_salamander', .8), blind_astronomer=('sand_djinn', .85), reed_heron=('glass_wasp', .7),
             wax_drowned=('sapro_beast', .68), ferryman=('sand_worm', .72), name_choir=('ether_medusa', .7), bound_ones=('thorn_shaman', .66), bell_warden=('frost_golem', .72), seamstress=('thorn_shaman', 1.2),
             snow_lure=('ether_moth', .72), vow_twin=('ether_medusa', 1.25), fencer=('glass_wasp', .86), chandelier=('prism_golem', 1.2), signing_hand=('dune_scorpion', .7), patchling=('sporeling', .76), thread_spindle=('sun_beetle', 1.3))


def make(src, out, rate, room, codec):
    os.makedirs(os.path.dirname(out), exist_ok=True)
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', src, '-af', 'aresample=44100,asetrate=%d,aresample=44100,%s,alimiter=limit=.95' % (44100 * rate, room or 'anull'), *codec, out], check=True)


jobs = []
at = lambda *p: os.path.join(ROOT, *p)
OGG, MP3 = ['-c:a', 'libvorbis', '-q:a', '3'], ['-c:a', 'libmp3lame', '-b:a', '96k']
for name, (src, rate, room) in MUSIC.items():
    jobs += [(at('assets/music', src + '.ogg'), at('assets/music', name + '.ogg'), rate, room, OGG), (at('assets/music', src + '.ogg'), at('tools/web/music', name + '.mp3'), rate, room, MP3)]
for name, (src, rate, room) in AMBIENCE.items():
    jobs.append((at('assets/ambience', src + '.ogg'), at('assets/ambience', name + '.ogg'), rate, room, OGG))
for name, (src, rate, room) in VOICES.items():
    jobs += [(at('assets/sfx', '%s_%s.ogg' % (src, part)), at('assets/sfx', '%s_%s.ogg' % (name, part)), rate, room, OGG) for part in ('roar', 'charge', 'cry', 'death')]
for name, (src, rate) in CRIES.items():
    jobs.append((at('assets/sfx/cry_%s.ogg' % src), at('assets/sfx/cry_%s.ogg' % name), rate, '', OGG))
jobs.append((at('assets/sfx/downed.ogg'), at('assets/sfx/error.ogg'), 1.5, '', OGG))           # acertijo fallado
with ThreadPoolExecutor(4) as pool:
    list(pool.map(lambda job: make(*job), jobs))
print(len(jobs), 'sonidos')
