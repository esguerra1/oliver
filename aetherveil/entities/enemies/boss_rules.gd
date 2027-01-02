class_name BossRules
## Números comunes a todos los jefes. Los daños de cada ataque están en el guion de su jefe.

# --- Postura: aguante aparte de la vida. Solo se rompe durante un Ataque Cargado.
## Daño que aguanta, como parte de su vida máxima.
const POSTURE: float = 0.06
## Fuera del Ataque Cargado los golpes la desgastan menos y nunca por debajo de este mínimo.
const POSTURE_CHIP: float = 0.35
const POSTURE_FLOOR: float = 0.45
## Lo que recupera por segundo si nadie le pega durante POSTURE_REST.
const POSTURE_REGEN: float = 0.05
const POSTURE_REST: float = 4.0
## Control: aturdir (por segundo de aturdimiento, más un fijo) y cortar (Ultimates) desgastan de golpe.
const POSTURE_STUN := Vector2(0.10, 0.40)
const POSTURE_CUT: float = 0.45
const POSTURE_BLIND: float = 0.30
const BROKEN_TIME: float = 3.0
## Segundos de Ultimate que gana todo el grupo al romperle la postura.
const BROKEN_RUSH: float = 3.0
## Daño extra mientras está roto: los críticos, bastante más.
const BROKEN_CRIT: float = 1.35
const BROKEN_HIT: float = 1.15

# --- Ataque Cargado: cada cuántos ataques, según la fase, y aviso mínimo que siempre se respeta.
const CHARGE_EVERY: Array[int] = [5, 4, 4]
const CHARGE_WINDUP: float = 2.6
const CHARGE_LEAST: float = 2.0
## Ningún otro ataque avisa con menos tiempo que esto, por muy furioso que esté.
const WINDUP_LEAST: float = 0.55

# --- Reacciones (BossMind).
const FAR: float = 185.0
const FAR_TIME: float = 2.4
const CROWD: float = 46.0
const CROWD_TIME: float = 1.6
## Entre una burla y la siguiente.
const GLOAT_WAIT: float = 15.0
const PREY_TIME: float = 2.6
const REACT_WAIT: Array[float] = [8.0, 6.0, 5.0]
const BLIND_WAIT: float = 11.0
const BLIND_LONGEST: float = 1.5

# --- Cadenas: cuánto separa un eslabón del siguiente y cuánto más descansa al acabar, por cada uno.
const LINK: float = 0.10
const WINDED: float = 0.45
## Cuánto aguanta de más un golpe retrasado, y cuántas veces tiene que haberlo enseñado antes.
const DRAG: float = 1.38
const DRAG_AFTER: int = 2

# --- Guardia: solo de frente, y nunca mientras descansa de un ataque suyo: ese hueco es del jugador.
const GUARD_TIME: float = 1.25
## Un instante para verla venir antes de que desvíe.
const GUARD_RAISE: float = 0.22
## Parte del daño que pasa, y de cerca cuánto cuenta como cuerpo a cuerpo (más su radio).
const GUARD_LEAK: float = 0.12
const GUARD_REACH: float = 92.0
## Coseno del abanico que cubre: por detrás y por los lados, no.
const GUARD_FRONT: float = 0.15
## Golpes de lejos que aguanta antes de ir a buscar a quien tira.
const GUARD_SHOTS: int = 4
## Un golpe que aturde tanto, o que corta, le rompe la guardia.
const GUARD_BREAKER: float = 0.4
const GUARD_BROKEN: float = 1.8
## Respuesta tras desviar: aviso corto, pero siempre se puede ver. Esquivarla en el momento justo lo deja vendido.
const RIPOSTE_WINDUP: float = 0.66
const RIPOSTE_OPEN: float = 1.5
## Postura que pierde cuando alguien lo esquiva en el momento justo.
const POSTURE_DODGED: float = 0.08
## Segundos entre golpe y golpe para que cuenten como seguidos.
const PRESS_MEMORY: float = 1.7
## Ve a alguien beber: lo que tarda en reaccionar y a qué distancia.
const PUNISH_DELAY: float = 0.28
const PUNISH_RANGE: float = 270.0
## Cada dificultad afila el ingenio de todos.
const SHARPER: float = 0.15

# --- Fases: por debajo de esta parte de su vida, la segunda. Todo va más rápido y cada ataque gana algo.
const RAGE_AT: float = 0.5
const RAGE_TEMPO: float = 0.78
const RAGE_SPEED: float = 1.4

# --- Ritmo: tras cada ataque hay un hueco para castigarlo, y no empieza otro hasta que el suyo ha caído del todo.
const RECOVER: float = 0.75
const BREATH: float = 0.45
## Refuerzos: solo en la segunda fase y si el duelo se alarga. Cuántos, a solas o en grupo.
const HELP_FIRST: float = 16.0
const HELP_EVERY: float = 36.0
const HELP: Array[int] = [2, 3]

# --- Muerte: segundo del último fogonazo (ahí cae el botín) y lo que tarda en irse.
const LAST_FLASH: float = 2.1
const DEATH_TIME: float = 3.4

# --- Aguante extra: por dificultad (Normal, Corrupto, Cataclismo) y por jugadores (1 a 4).
const HEALTH: Array[float] = [1.0, 1.25, 1.4]
## Se suma a EnemySpawner.HEALTH_PER_PLAYER: cuatro pegan a la vez y el jefe solo mira a uno.
const CROWD_HEALTH: Array[float] = [1.0, 1.3, 1.7, 2.05]
## Lo que tarda en cambiar de fase.
const CHANGE_TIME: Array[float] = [1.5, 1.22, 1.15]

# --- Frenesí de Éter: si el duelo se alarga.
const FRENZY_AT: float = 300.0
const FRENZY_WARN: float = 30.0
const FRENZY_TEMPO: float = 0.83
const FRENZY_DAMAGE: float = 1.10
const FRENZY_ECHO: float = 25.0


static func health(difficulty: int, players: int) -> float:
	return HEALTH[clampi(difficulty, 0, 2)] * CROWD_HEALTH[clampi(players, 1, 4) - 1]

## Cada cuánto provoca en plena pelea, y lo que espera entre frase y frase para que dé tiempo a leerlas.
const TAUNT_EVERY := Vector2(11.0, 17.0)
const TAUNT_GAP: float = 6.5
const MOCK_HITS: int = 3
