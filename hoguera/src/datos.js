// Qué efectos de pixelfx se usan y todo el equilibrio del juego.
const V = "../vendor/pixelfx/src/fx/";
const AZUL = ["#0a1230", "#12265e", "#1c4a9a", "#2f7fd8", "#5cb8f8", "#b0e6ff", "#f2fcff"];
const ROJO = ["#1c0610", "#4a0f1c", "#8a1a24", "#d03a2c", "#f4703c", "#ffb060", "#fff0c8"];

/** nombre: [archivo, opciones para hornear()] */
export const EFECTOS = {
  hoguera: ["fire/campfire", { fps: 12 }],
  slime: ["critters/slime", { golpe: true }],
  slimeAzul: ["critters/slime", { golpe: true, palette: AZUL }],
  slimeRojo: ["critters/slime", { golpe: true, palette: ROJO }],
  murcielago: ["critters/bat", { golpe: true }],
  serpiente: ["critters/snake", { golpe: true }],
  fantasma: ["critters/ghost", { golpe: true, fps: 12 }],
  fuego: ["critters/wisp", { golpe: true, fps: 12 }],
  ojo: ["critters/eyeball", { golpe: true, fps: 12 }],
  calavera: ["critters/flying-skull", { golpe: true, fps: 12 }],
  bola: ["fire/fireball", {}],
  explosion: ["explosions/small-explosion", { fps: 18, hasta: 2.2, size: 0.5 }],
  novaAtras: ["ice/frost-nova", { desde: 0.3, hasta: 2.9, capa: "back" }],
  novaDelante: ["ice/frost-nova", { desde: 0.3, hasta: 2.9, capa: "front" }],
  rayo: ["lightning/lightning-strike", { fps: 18, desde: 0.5, hasta: 2.2 }],
  tajo: ["melee/spin-slash", { fps: 24 }],
  orbe: ["arcane/arcane-orb", { fps: 12 }],
  meteoro: ["fire/meteor", { hasta: 3.4 }],
  lanza: ["ice/ice-lance", {}],
  disparo: ["projectiles/plasma-shot", { palette: ["#14041c", "#3c0c48", "#7c1a80", "#c434a8", "#f468c0", "#ffb8dc", "#ffffff"] }],
  chispa: ["impacts/hit-spark", { fps: 24 }],
  humo: ["spawn/poof", { fps: 20, desde: 0.3, hasta: 1.2, mitad: true }],
  humoJefe: ["spawn/poof", { fps: 18, desde: 0.12 }],
  portal: ["spawn/spawn-portal", {}],
  gema1: ["pickups/gem-spin", { fps: 10, mitad: true, palette: ["#04101a", "#0a2a4a", "#125a8a", "#1c94c8", "#48ccf0", "#98ecff", "#d8faff", "#ffffff"] }],
  gema2: ["pickups/gem-spin", { fps: 10, mitad: true, palette: ["#04140a", "#0a3a1c", "#127a34", "#28b44c", "#64e070", "#b0f8a0", "#e4ffd4", "#ffffff"] }],
  gema3: ["pickups/gem-spin", { fps: 10, mitad: true }],
  corazon: ["pickups/heart-pickup", { fps: 12 }],
  brasa: ["pickups/crystal-shard", { fps: 10 }],
  destello: ["pickups/collect-burst", { fps: 20 }],
  pocion: ["pickups/potion", { fps: 10 }],
  estrella: ["pickups/power-star", { fps: 10 }],
  esfera: ["pickups/xp-orb", { fps: 10 }],
  cura: ["holy/heal-aoe", { reach: 60 }],
  nivel: ["ui/level-up", { fps: 18, text: "NIVEL +1" }],
  moneda: ["pickups/coin-spin", { fps: 10 }],
};
export const cargar = (nombre) => import(V + EFECTOS[nombre][0] + ".js");

// alto: a qué altura del suelo queda el centro del cuerpo; r: radio de golpe
export const ENEMIGOS = {
  slime: { hp: 13, vel: 27, dano: 8, r: 12, alto: 9, xp: 1 },
  murcielago: { hp: 8, vel: 56, dano: 6, r: 9, alto: 0, vuela: true, xp: 1 },
  slimeAzul: { hp: 34, vel: 31, dano: 11, r: 12, alto: 9, xp: 2 },
  serpiente: { hp: 24, vel: 44, dano: 10, r: 14, alto: 6, xp: 2 },
  fantasma: { hp: 42, vel: 36, dano: 11, r: 13, alto: 34, vuela: true, xp: 2 },
  fuego: { hp: 26, vel: 62, dano: 10, r: 11, alto: 38, vuela: true, xp: 2 },
  ojo: { hp: 56, vel: 30, dano: 12, r: 13, alto: 50, vuela: true, xp: 4, tira: 3.6 },
  slimeRojo: { hp: 78, vel: 38, dano: 15, r: 12, alto: 9, xp: 4 },
  calavera: { hp: 95, vel: 42, dano: 17, r: 13, alto: 48, vuela: true, xp: 6 },
};
export const JEFES = {
  reySlime: { hoja: "slime", nombre: "Rey Slime", hp: 1100, vel: 24, dano: 22, r: 34, alto: 26, esc: 3, xp: 0, invoca: 4 },
  calaveron: { hoja: "calavera", nombre: "La Calavera Ancestral", hp: 4200, vel: 30, dano: 28, r: 34, alto: 96, esc: 2, xp: 0, tira: 2.6, corona: true },
};

// cada oleada: quién sale (con su peso) y cuántos por segundo
export const SEG_OLEADA = 40;
export const OLEADAS = [
  { q: { slime: 1 }, ritmo: 1.1 },
  { q: { slime: 3, murcielago: 2 }, ritmo: 1.9 },
  { q: { slime: 3, murcielago: 2, serpiente: 2 }, ritmo: 2.6 },
  { q: { slimeAzul: 3, serpiente: 2, murcielago: 2 }, ritmo: 3.2 },
  { q: { slime: 3, slimeAzul: 2, murcielago: 1 }, ritmo: 2.8, jefe: "reySlime" },
  { q: { slimeAzul: 2, fantasma: 3, murcielago: 2 }, ritmo: 4.0 },
  { q: { fantasma: 3, fuego: 3, serpiente: 2 }, ritmo: 4.6 },
  { q: { ojo: 1, fuego: 3, slimeAzul: 3 }, ritmo: 5.2 },
  { q: { ojo: 1, slimeRojo: 3, fantasma: 3, fuego: 2 }, ritmo: 5.8 },
  { q: { calavera: 1, slimeRojo: 3, fuego: 2 }, ritmo: 4.6, jefe: "calaveron" },
];

export const TOPE_ARMA = 6, TOPE_PASIVA = 5, MAX_ARMAS = 5;
export const ARMAS = {
  fuego: { nombre: "Bola de fuego", icono: "bola", ic: 3, texto: "Vuela al enemigo más cercano y explota.",
    cd: (n) => 1.25 - n * 0.06, dano: (n) => 13 + n * 6, radio: (n) => 26 + n * 3, cuantas: (n) => 1 + (n >= 3) + (n >= 5) },
  tajo: { nombre: "Tajo giratorio", icono: "tajo", ic: 4, texto: "Corta todo lo que tengas alrededor.",
    cd: (n) => 1.7 - n * 0.1, dano: (n) => 12 + n * 7, radio: (n) => 50 + n * 5 },
  rayo: { nombre: "Rayo", icono: "rayo", ic: 5, texto: "Cae del cielo sobre un enemigo al azar.",
    cd: (n) => 2.7 - n * 0.15, dano: (n) => 28 + n * 11, radio: () => 34, cuantas: (n) => 1 + (n >= 3) + (n >= 5) },
  nova: { nombre: "Nova de hielo", icono: "novaDelante", ic: 14, texto: "Un anillo de hielo que daña y frena.",
    cd: (n) => 6 - n * 0.45, dano: (n) => 14 + n * 9, radio: () => 104 },
  orbes: { nombre: "Orbes arcanos", icono: "orbe", ic: 0, texto: "Giran a tu alrededor y golpean al tocar.",
    cd: () => 0, dano: (n) => 8 + n * 5, radio: () => 64, cuantas: (n) => 2 + (n >= 3) + (n >= 5) },
  lanza: { nombre: "Lanza de hielo", icono: "lanza", ic: 2, texto: "Atraviesa a todos los que estén en fila.",
    cd: (n) => 2 - n * 0.13, dano: (n) => 20 + n * 9, radio: () => 11, cuantas: (n) => 1 + (n >= 4) },
  meteoro: { nombre: "Meteoro", icono: "meteoro", ic: 11, texto: "Lento, pero arrasa donde hay más enemigos.",
    cd: (n) => 7.5 - n * 0.5, dano: (n) => 60 + n * 28, radio: (n) => 54 + n * 4 },
};
export const PASIVAS = {
  fuerza: { nombre: "Fuerza", icono: "estrella", texto: "+12% de daño." },
  prisa: { nombre: "Prisa", icono: "moneda", texto: "Atacas un 8% más rápido." },
  botas: { nombre: "Botas ligeras", icono: "esfera", texto: "+8% de velocidad." },
  vida: { nombre: "Vitalidad", icono: "corazon", texto: "+20 de vida máxima, y te cura 20." },
  iman: { nombre: "Imán", icono: "gema1", texto: "Recoges gemas desde más lejos." },
  regen: { nombre: "Regeneración", icono: "pocion", texto: "Recuperas vida poco a poco." },
};
export const xpPara = (nivel) => Math.round(4 + nivel * 4.6 + nivel ** 1.85);
