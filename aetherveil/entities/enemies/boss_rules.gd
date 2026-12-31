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
## Daño extra mientras está roto: los críticos, bastante más.
const BROKEN_CRIT: float = 1.35
const BROKEN_HIT: float = 1.15

# --- Ataque Cargado: cada cuántos ataques, según la fase, y aviso mínimo que siempre se respeta.
const CHARGE_EVERY: Array[int] = [4, 4, 3]
const CHARGE_WINDUP: float = 2.6
const CHARGE_LEAST: float = 2.0
## Ningún otro ataque avisa con menos tiempo que esto, por muy furioso que esté.
const WINDUP_LEAST: float = 0.55

# --- Reacciones (BossMind).
const FAR: float = 165.0
const FAR_TIME: float = 2.4
const CROWD: float = 46.0
const CROWD_TIME: float = 1.6
const PREY_TIME: float = 2.6
const REACT_WAIT: Array[float] = [8.0, 6.5, 5.5]
const BLIND_WAIT: float = 11.0
const BLIND_LONGEST: float = 1.5

# --- Aguante extra: por dificultad (Normal, Corrupto, Cataclismo) y por jugadores (1 a 4).
const HEALTH: Array[float] = [1.0, 1.2, 1.25]
const CROWD_HEALTH: Array[float] = [1.0, 1.0, 1.1, 1.2]
## Lo que tarda en cambiar de fase.
const CHANGE_TIME: Array[float] = [1.5, 1.22, 1.15]

# --- Frenesí de Éter: si el duelo se alarga.
const FRENZY_AT: float = 240.0
const FRENZY_WARN: float = 30.0
const FRENZY_TEMPO: float = 0.83
const FRENZY_DAMAGE: float = 1.10
const FRENZY_ECHO: float = 25.0


static func health(difficulty: int, players: int) -> float:
	return HEALTH[clampi(difficulty, 0, 2)] * CROWD_HEALTH[clampi(players, 1, 4) - 1]
