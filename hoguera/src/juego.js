import { EFECTOS, cargar, ENEMIGOS, JEFES, OLEADAS, SEG_OLEADA, ARMAS, PASIVAS, TOPE_ARMA, TOPE_PASIVA, MAX_ARMAS, xpPara } from "./datos.js";
import { hornear, hornearHeroe, pinta } from "./sprites.js";
import { prepararMundo, suelo, adornos, noche } from "./mundo.js";
import { suena, encender, silenciar, estaMudo } from "./sonido.js";

const $ = (id) => document.getElementById(id), TAU = Math.PI * 2;
const cv = $("juego"), g = cv.getContext("2d", { alpha: false });
const quieto = matchMedia("(prefers-reduced-motion: reduce)").matches;
const al = (a, b) => a + Math.random() * (b - a), tope = (v, a, b) => Math.max(a, Math.min(b, v));
const H = {}; // hojas de sprites
let W = 480, A = 270, J = null, modo = "carga";

function medir() {
  const d = devicePixelRatio || 1, w = innerWidth * d, h = innerHeight * d;
  const e = Math.max(1, Math.round(Math.min(w / 235, h / 265, Math.max(w, h) / 420)));
  W = cv.width = Math.max(1, Math.ceil(w / e)); A = cv.height = Math.max(1, Math.ceil(h / e));
  cv.style.width = (W * e) / d + "px"; cv.style.height = (A * e) / d + "px";
  g.imageSmoothingEnabled = false;
}
addEventListener("resize", medir); medir();

// ---------------------------------------------------------------- partida
function nueva() {
  return {
    t: 0, ola: 0, tOla: 0, sale: 0, jefe: null, infinito: false, muertes: 0, temblor: 0, camX: 0, camY: -20,
    x: 0, y: 46, vx: 0, vy: 0, mira: 1, rumbo: 0, vida: 100, vidaMax: 100, inv: 0, nivel: 1, xp: 0, brasas: 0, fuego: 100,
    armas: { fuego: 1 }, cd: { fuego: 0.4 }, pas: {}, giro: 0, porSubir: 0,
    en: [], tiros: [], malos: [], fx: [], cosas: [], num: [], luego: [],
  };
}
const pas = (k) => J.pas[k] ?? 0;
const radioFuego = () => (J.fuego > 0 ? 58 + J.fuego * 0.55 : 0);
const alCalor = () => Math.hypot(J.x, J.y * 1.25) < radioFuego();
const fuerza = () => (1 + pas("fuerza") * 0.12) * (alCalor() ? 1.25 : 1);

function efecto(h, x, y, o = {}) { if (J.fx.length < 130) J.fx.push({ h: H[h], x, y, t: 0, ...o }); }
function despues(s, fn) { J.luego.push({ s, fn }); }
function numero(x, y, n, color = "#fff0cf") { if (J.num.length < 60) J.num.push({ x: x + al(-5, 5), y, n: String(Math.round(n)), t: 0, color }); }
function tiembla(n) { if (!quieto) J.temblor = Math.max(J.temblor, n); }

function crear(tipo, x, y) {
  const j = JEFES[tipo], b = j ?? ENEMIGOS[tipo], n = J.ola, k = j ? 1 + (n >= 10 ? (n - 9) * 0.35 : 0) : (1 + n * 0.16) * (n >= 10 ? 1.22 ** (n - 9) : 1);
  const e = { ...b, tipo, h: H[b.hoja ?? tipo], jefe: !!j, esc: b.esc ?? 1, hp: b.hp * k, hpMax: b.hp * k, x, y, t: al(0, 3), flash: 0, frio: 0, kx: 0, ky: 0, cdOrbe: 0, cdTiro: al(1.2, 3), flip: false, cd2: 4 };
  J.en.push(e);
  return e;
}
function borde() {
  const a = al(0, TAU), rx = W / 2 + 40, ry = A / 2 + 60, c = Math.cos(a), s = Math.sin(a), k = 1 / Math.max(Math.abs(c) / rx, Math.abs(s) / ry);
  return [J.x + c * k, J.y + s * k];
}
function sortear(q) {
  let s = Object.values(q).reduce((a, b) => a + b, 0) * Math.random();
  for (const [k, v] of Object.entries(q)) if ((s -= v) <= 0) return k;
  return Object.keys(q)[0];
}

function pega(e, d, kx = 0, ky = 0, color) {
  if (e.hp <= 0) return;
  d *= fuerza() * al(0.9, 1.1);
  e.hp -= d; e.flash = 0.09;
  const k = e.jefe ? 0.08 : 1;
  e.kx += kx * k; e.ky += ky * k;
  numero(e.x, e.y - e.alto - 14, d, color);
  suena("golpe", 0.06);
  if (e.hp <= 0) muere(e);
}
function muere(e) {
  J.muertes++;
  suena("muerte", 0.05);
  efecto(e.jefe ? "humoJefe" : "humo", e.x, e.y - Math.max(0, e.alto - 8), { esc: e.jefe ? 2 : 1 });
  if (e.jefe) {
    tiembla(9); suena("meteoro");
    for (let i = 0; i < 6; i++) despues(i * 0.16, () => { efecto("explosion", e.x + al(-40, 40), e.y + al(-20, 20)); suena("explosion"); });
    for (let i = 0; i < 14; i++) J.cosas.push({ q: "gema3", x: e.x + al(-50, 50), y: e.y + al(-34, 34), t: al(0, 2), v: 10 });
    J.cosas.push({ q: "corazon", x: e.x, y: e.y + 10, t: 0 });
    J.jefe = null;
    if (e.corona && !J.infinito) { for (const o of J.en) if (o !== e && o.hp > 0) { o.hp = 0; efecto("humo", o.x, o.y - o.alto); } despues(2.4, ganar); }
    else siguiente();
    return;
  }
  const q = Math.random();
  if (q < 0.045) J.cosas.push({ q: "brasa", x: e.x, y: e.y, t: 0 });
  else if (q < 0.057) J.cosas.push({ q: "corazon", x: e.x, y: e.y, t: 0 });
  else if (J.cosas.length < 260) J.cosas.push({ q: e.xp >= 4 ? "gema3" : e.xp >= 2 ? "gema2" : "gema1", x: e.x, y: e.y, t: al(0, 2), v: e.xp });
  else { const c = J.cosas.find((o) => o.v); if (c) { c.v += e.xp; c.q = "gema3"; } }
}
/** Daña a todos en un óvalo aplastado, como se ve el suelo. */
function area(x, y, r, d, o = {}) {
  let n = 0;
  for (const e of [...J.en]) {
    const dx = e.x - x, dy = (e.y - y) * 1.5, q = Math.hypot(dx, dy);
    if (e.hp <= 0 || q > r + e.r) continue;
    n++;
    if (o.frio) e.frio = e.jefe ? o.frio * 0.4 : o.frio;
    pega(e, d, (dx / (q || 1)) * (o.empuje ?? 60), (dy / (q || 1)) * (o.empuje ?? 60), o.color);
  }
  return n;
}
const enVista = (e, m = 10) => Math.abs(e.x - J.x) < W / 2 + m && Math.abs(e.y - J.y) < A / 2 + m;
function cercanos(n) {
  return J.en.filter((e) => e.hp > 0 && enVista(e)).sort((a, b) => (a.x - J.x) ** 2 + (a.y - J.y) ** 2 - (b.x - J.x) ** 2 - (b.y - J.y) ** 2).slice(0, n);
}

// ---------------------------------------------------------------- armas. Devuelven false si no había a quién atacar
const ATAQUE = {
  fuego(n, a) {
    const b = cercanos(a.cuantas(n));
    if (!b.length) return false;
    for (const e of b) {
      const r = Math.atan2(e.y - J.y, e.x - J.x);
      J.tiros.push({ h: H.bola, x: J.x + Math.cos(r) * 10, y: J.y, rot: r, v: 230, t: 0, vida: 1.7, r: 9, da: (o, t) => { efecto("explosion", t.x, t.y - 8); suena("explosion", 0.12); area(t.x, t.y, a.radio(n), a.dano(n)); return true; } });
    }
    suena("bola", 0.1);
  },
  lanza(n, a) {
    const b = cercanos(a.cuantas(n));
    if (!b.length) return false;
    for (const e of b) {
      const r = Math.atan2(e.y - J.y, e.x - J.x), ya = new Set();
      J.tiros.push({ h: H.lanza, x: J.x, y: J.y, rot: r, v: 360, t: 0, vida: 1.4, r: a.radio(n), da: (o, t) => { if (!ya.has(o)) { ya.add(o); efecto("chispa", o.x, o.y - o.alto); o.frio = Math.max(o.frio, 0.5); pega(o, a.dano(n), Math.cos(t.rot) * 70, Math.sin(t.rot) * 70, "#a6ecff"); } } });
    }
    suena("lanza");
  },
  tajo(n, a) {
    if (!J.en.some((e) => e.hp > 0 && Math.hypot(e.x - J.x, (e.y - J.y) * 1.5) < a.radio(n) + e.r + 14)) return false;
    const mio = J;
    efecto("tajo", 0, 0, { sigue: true, esc: a.radio(n) / 55 });
    suena("tajo");
    despues(0.09, () => mio === J && area(J.x, J.y, a.radio(n), a.dano(n), { empuje: 130 }));
  },
  rayo(n, a) {
    const b = J.en.filter((e) => e.hp > 0 && enVista(e, -10));
    if (!b.length) return false;
    for (let i = 0; i < a.cuantas(n) && b.length; i++) {
      const e = b.splice((Math.random() * b.length) | 0, 1)[0], o = { x: e.x, y: e.y };
      despues(i * 0.14, () => {
        efecto("rayo", o.x, o.y);
        despues(0.26, () => { area(o.x, o.y, a.radio(n), a.dano(n), { color: "#b0e6ff" }); suena("rayo", 0.1); tiembla(1.5); });
      });
    }
  },
  nova(n, a) {
    if (!cercanos(1).length) return false;
    const x = J.x, y = J.y;
    efecto("novaAtras", x, y, { suelo: true }); efecto("novaDelante", x, y, { y1: 24 });
    despues(0.14, () => suena("nova"));
    // el hielo crece hacia fuera: tres anillos de daño, cada enemigo solo una vez
    const ya = new Set();
    for (let i = 1; i <= 3; i++) despues(0.12 + i * 0.13, () => {
      for (const e of [...J.en]) if (e.hp > 0 && !ya.has(e) && Math.hypot(e.x - x, (e.y - y) * 1.5) < (a.radio(n) * i) / 3 + e.r) { ya.add(e); e.frio = e.jefe ? 1 : 2.6; pega(e, a.dano(n), 0, 0, "#a6ecff"); }
    });
  },
  meteoro(n, a) {
    const b = J.en.filter((e) => e.hp > 0 && enVista(e, -20));
    if (!b.length) return false;
    let mejor = b[0], m = -1;
    for (let i = 0; i < 12; i++) {
      const e = b[(Math.random() * b.length) | 0];
      let c = 0; for (const o of b) if (Math.hypot(o.x - e.x, o.y - e.y) < 56) c += o.jefe ? 8 : 1;
      if (c > m) { m = c; mejor = e; }
    }
    const { x, y } = mejor;
    efecto("meteoro", x, y);
    despues(0.62, () => { area(x, y, a.radio(n), a.dano(n), { empuje: 170, color: "#ffc23d" }); suena("meteoro"); tiembla(5); });
  },
};

function orbes(dt) {
  const n = J.armas.orbes;
  if (!n) return;
  const a = ARMAS.orbes, c = a.cuantas(n), r = a.radio(n);
  J.giro += dt * 2.5 * (1 + pas("prisa") * 0.08);
  for (const e of J.en) e.cdOrbe -= dt;
  for (let i = 0; i < c; i++) {
    const [x, y] = orbe(i, c, r);
    for (const e of J.en) if (e.hp > 0 && e.cdOrbe <= 0 && Math.hypot(e.x - x, (e.y - y) * 1.2) < 16 + e.r) { e.cdOrbe = 0.45; pega(e, a.dano(n), (e.x - J.x) * 0.9, (e.y - J.y) * 0.9, "#d8a8ff"); }
  }
}
const orbe = (i, c, r) => { const a = J.giro + (i / c) * TAU; return [J.x + Math.cos(a) * r, J.y + Math.sin(a) * r * 0.72]; };

// ---------------------------------------------------------------- oleadas
const ola = () => OLEADAS[Math.min(J.ola, OLEADAS.length - 1)];
function siguiente() {
  J.ola++; J.tOla = 0;
  anunciaOla();
}
function anunciaOla() {
  const jefe = jefeDe(J.ola);
  if (jefe) {
    aviso("Oleada " + (J.ola + 1), "Se acerca algo grande…");
    const x = J.x + (J.x > 0 ? -110 : 110), y = J.y - 20;
    despues(3, () => { efecto("portal", x, y, { esc: 1 }); suena("jefe"); });
    despues(4, () => { J.jefe = crear(jefe, x, y); tiembla(6); aviso(JEFES[jefe].nombre, "Derrótalo para seguir"); });
  } else { aviso("Oleada " + (J.ola + 1), J.ola === 0 ? "Muévete: los hechizos salen solos" : ["Más hambrientos que antes", "Vigila el fuego", "No te quedes quieto"][J.ola % 3]); suena("oleada"); }
}
const jefeDe = (n) => (n < 10 ? OLEADAS[n].jefe : n % 5 === 4 ? (n % 2 ? "calaveron" : "reySlime") : null);
let tAviso = 0;
function aviso(a, b) { const e = $("aviso"); e.children[0].textContent = a; e.children[1].textContent = b; e.classList.add("ver"); tAviso = 2.8; }

// ---------------------------------------------------------------- control
const teclas = new Set(), dedo = { id: null, x0: 0, y0: 0, dx: 0, dy: 0 };
const DIR = { KeyW: [0, -1], ArrowUp: [0, -1], KeyS: [0, 1], ArrowDown: [0, 1], KeyA: [-1, 0], ArrowLeft: [-1, 0], KeyD: [1, 0], ArrowRight: [1, 0] };
addEventListener("keydown", (e) => {
  if (DIR[e.code]) { teclas.add(e.code); if (modo === "juego") e.preventDefault(); }
  if (e.repeat) return;
  if (e.code === "Escape" || e.code === "KeyP") { if (modo === "juego") pausar(); else if (modo === "pausa") seguir(); }
  if (e.code === "KeyM") cambiarMudo();
  if (modo === "subir" && /^(Digit|Numpad)[123]$/.test(e.code)) $("cartas").children[+e.code.slice(-1) - 1]?.click();
});
addEventListener("keyup", (e) => teclas.delete(e.code));
addEventListener("blur", () => { teclas.clear(); soltar(); if (modo === "juego") pausar(); });
document.addEventListener("visibilitychange", () => { if (document.hidden && modo === "juego") pausar(); });
cv.addEventListener("pointerdown", (e) => {
  if (modo !== "juego" || dedo.id !== null) return;
  dedo.id = e.pointerId; dedo.x0 = e.clientX; dedo.y0 = e.clientY; dedo.dx = dedo.dy = 0;
  try { cv.setPointerCapture(e.pointerId); } catch {}
  $("dedo").hidden = false; verDedo();
});
cv.addEventListener("pointermove", (e) => {
  if (e.pointerId !== dedo.id) return;
  const x = e.clientX - dedo.x0, y = e.clientY - dedo.y0, d = Math.hypot(x, y), k = d > 48 ? 48 / d : 1;
  dedo.dx = x * k; dedo.dy = y * k; verDedo();
});
function soltar(e) { if (e && e.pointerId !== dedo.id) return; dedo.id = null; dedo.dx = dedo.dy = 0; $("dedo").hidden = true; }
cv.addEventListener("pointerup", soltar); cv.addEventListener("pointercancel", soltar);
cv.addEventListener("contextmenu", (e) => e.preventDefault());
function verDedo() { const d = $("dedo"); d.style.left = dedo.x0 + "px"; d.style.top = dedo.y0 + "px"; d.firstElementChild.style.transform = `translate(${dedo.dx}px,${dedo.dy}px)`; }
function rumbo() {
  let x = 0, y = 0;
  for (const k of teclas) { x += DIR[k][0]; y += DIR[k][1]; }
  x = Math.sign(x); y = Math.sign(y);
  if (!x && !y && dedo.id !== null && Math.hypot(dedo.dx, dedo.dy) > 7) { x = dedo.dx / 48; y = dedo.dy / 48; const d = Math.hypot(x, y); if (d < 0.6) { x *= 0.6 / d; y *= 0.6 / d; } }
  const d = Math.hypot(x, y);
  return d > 1 ? [x / d, y / d] : [x, y];
}

// ---------------------------------------------------------------- un paso
function herir(d, quien) {
  if (J.inv > 0 || J.vida <= 0) return;
  J.vida -= d; J.inv = 0.7;
  numero(J.x, J.y - 42, d, "#ff7a6a"); suena("dano"); tiembla(4);
  if (quien) { const k = Math.hypot(J.x - quien.x, J.y - quien.y) || 1; J.vx += ((J.x - quien.x) / k) * 130; J.vy += ((J.y - quien.y) / k) * 130; }
  if (J.vida <= 0) { J.vida = 0; efecto("humo", J.x, J.y - 18); despues(1.3, perder); suena("fin"); }
}
function curar(n) { J.vida = Math.min(J.vidaMax, J.vida + n); }

function paso(dt) {
  J.t += dt; J.inv -= dt; J.temblor = Math.max(0, J.temblor - dt * 14);
  for (const l of [...J.luego]) if ((l.s -= dt) <= 0) { J.luego.splice(J.luego.indexOf(l), 1); l.fn(); if (modo !== "juego") return; }
  const vivo = J.vida > 0;
  // héroe
  const [mx, my] = vivo ? rumbo() : [0, 0], v = 82 * (1 + pas("botas") * 0.08);
  J.anda = Math.hypot(mx, my) > 0.1;
  if (Math.abs(mx) > 0.1) J.mira = mx < 0 ? -1 : 1;
  J.x += (mx * v + J.vx) * dt; J.y += (my * v * 0.86 + J.vy) * dt;
  const fr = Math.exp(-dt * 9); J.vx *= fr; J.vy *= fr;
  adornos(J.x - 40, J.y - 40, J.x + 40, J.y + 40, (a, x, y) => { const dx = J.x - x, dy = (J.y - y) * 1.4, d = Math.hypot(dx, dy), r = a.r + 5; if (d < r && d > 0) { J.x = x + (dx / d) * r; J.y = y + ((dy / d) * r) / 1.4; } });
  { const d = Math.hypot(J.x, J.y * 1.6); if (d < 17 && d > 0) { J.x *= 17 / d; J.y *= 17 / d; } }

  // hoguera
  const antes = J.fuego;
  J.fuego = Math.max(0, J.fuego - dt * 0.85);
  if (antes > 0 && J.fuego === 0) aviso("Se apagó la hoguera", "Los monstruos corren más. ¡Trae brasas!");
  if (vivo) {
    if (alCalor()) curar(dt * 1.2);
    curar(dt * 0.4 * pas("regen"));
    if (J.brasas && Math.hypot(J.x, J.y) < 62) {
      J.fuego = Math.min(100, J.fuego + J.brasas * 16); J.brasas = 0;
      efecto("destello", 0, -14); suena("brasa"); aviso("El fuego crece", "Aquí te curas y pegas un 25% más");
    }
  }

  // oleada
  J.tOla += dt;
  const o = ola(), hayJefe = jefeDe(J.ola);
  J.sale += dt * o.ritmo * (J.ola >= 10 ? 1 + (J.ola - 9) * 0.12 : 0.75 + 0.5 * Math.min(1, J.tOla / SEG_OLEADA));
  while (J.sale >= 1) { J.sale--; if (J.en.length < 150 && vivo) crear(sortear(o.q), ...borde()); }
  if (!hayJefe && J.tOla >= SEG_OLEADA) siguiente();

  // armas
  if (vivo) {
    for (const [k, n] of Object.entries(J.armas)) {
      if (k === "orbes") continue;
      J.cd[k] = (J.cd[k] ?? 0.3) - dt;
      if (J.cd[k] <= 0) J.cd[k] = ATAQUE[k](n, ARMAS[k]) === false ? 0.12 : ARMAS[k].cd(n) * 0.92 ** pas("prisa");
    }
    orbes(dt);
  }

  // enemigos: van hacia el héroe y se apartan entre ellos con una rejilla
  const rej = new Map(), C = 26, prisa = J.fuego > 0 ? 1 : 1.25;
  for (const e of J.en) { const k = Math.floor(e.x / C) * 4096 + Math.floor(e.y / C); (rej.get(k) ?? rej.set(k, []).get(k)).push(e); }
  for (const e of J.en) {
    if (e.hp <= 0) continue;
    const lento = e.frio > 0 ? 0.42 : 1;
    e.t += dt * lento; e.flash -= dt; e.frio -= dt;
    let dx = J.x - e.x, dy = J.y - e.y; const d = Math.hypot(dx, dy) || 1; dx /= d; dy /= d;
    let vel = e.vel * (1 + J.ola * 0.018) * prisa * lento;
    if (e.tira && !e.jefe && d < 120) vel *= d < 85 ? -0.4 : 0;
    // el slime solo avanza mientras salta
    if (/slime/i.test(e.tipo)) { const f = (e.t % 1.8) / 1.8; vel *= f > 0.45 && f < 0.85 ? 2 : 0.33; }
    e.x += (dx * vel + e.kx) * dt; e.y += (dy * vel * 0.86 + e.ky) * dt;
    const q = Math.exp(-dt * 8); e.kx *= q; e.ky *= q;
    if (Math.abs(dx) > 0.15) e.flip = dx < 0;
    if (!e.jefe) {
      const cx = Math.floor(e.x / C), cy = Math.floor(e.y / C);
      for (let i = -1; i <= 1; i++) for (let j = -1; j <= 1; j++) for (const b of rej.get((cx + i) * 4096 + cy + j) ?? []) {
        if (b === e || b.jefe) continue;
        const ax = e.x - b.x, ay = (e.y - b.y) * 1.3, r = (e.r + b.r) * 0.85, z = ax * ax + ay * ay;
        if (z < r * r && z > 0.01) { const s = Math.sqrt(z), f = ((r - s) / s) * dt * 5; e.x += ax * f; e.y += ay * f; }
      }
      if (d > Math.max(W, A) * 0.95) [e.x, e.y] = borde();
    }
    if (vivo && Math.hypot(J.x - e.x, (J.y - e.y) * 1.35) < e.r * 0.8 + 6) herir(e.dano, e);
    if (e.tira && vivo && enVista(e, 0) && (e.cdTiro -= dt * lento) <= 0) {
      e.cdTiro = e.tira;
      const n = e.jefe ? 10 : 1, a0 = Math.atan2(dy, dx);
      for (let i = 0; i < n; i++) J.malos.push({ x: e.x, y: e.y, rot: a0 + (i / n) * TAU, v: e.jefe ? 88 : 96, t: 0, d: e.dano * 0.7 });
    }
    if (e.invoca && (e.cd2 -= dt) <= 0) { e.cd2 = 5; for (let i = 0; i < e.invoca; i++) { const s = crear(J.ola > 6 ? "slimeRojo" : "slime", e.x + al(-30, 30), e.y + al(-10, 24)); s.kx = al(-160, 160); s.ky = al(-90, 90); } }
  }
  J.en = J.en.filter((e) => e.hp > 0);

  // proyectiles
  for (const t of J.tiros) {
    t.t += dt; t.x += Math.cos(t.rot) * t.v * dt; t.y += Math.sin(t.rot) * t.v * dt;
    for (const e of J.en) if (e.hp > 0 && Math.hypot(e.x - t.x, e.y - t.y) < e.r + t.r && t.da(e, t)) { t.t = 99; break; }
  }
  J.tiros = J.tiros.filter((t) => t.t < t.vida);
  for (const t of J.malos) {
    t.t += dt; t.x += Math.cos(t.rot) * t.v * dt; t.y += Math.sin(t.rot) * t.v * dt;
    if (vivo && Math.hypot(J.x - t.x, J.y - t.y) < 10) { herir(t.d, t); efecto("chispa", t.x, t.y - 18); t.t = 99; }
  }
  J.malos = J.malos.filter((t) => t.t < 5);

  // gemas, corazones y brasas
  const iman = 34 * (1 + pas("iman") * 0.35);
  for (const c of J.cosas) {
    c.t += dt;
    const dx = J.x - c.x, dy = J.y - c.y, d = Math.hypot(dx, dy);
    if (!vivo) continue;
    if (d < iman && c.t > 0.25) c.va = true;
    if (c.va) { const s = Math.min(d, (120 + c.t * 40 + 90) * dt); c.x += (dx / (d || 1)) * s; c.y += (dy / (d || 1)) * s; }
    if (d < 9) {
      c.fin = true;
      if (c.v) { J.xp += c.v; suena("gema", 0.04); }
      else if (c.q === "corazon") { curar(25); numero(J.x, J.y - 44, 25, "#8cf08c"); efecto("cura", 0, 0, { sigue: true }); suena("cura"); }
      else { J.brasas++; suena("elegir"); if (!J.supo) { J.supo = true; aviso("¡Una brasa!", "Llévala a la hoguera: sigue la flecha"); } }
    }
  }
  J.cosas = J.cosas.filter((c) => !c.fin);
  while (J.xp >= xpPara(J.nivel)) { J.xp -= xpPara(J.nivel); J.nivel++; J.porSubir++; efecto("nivel", 0, 0, { sigue: true }); }

  for (const f of J.fx) f.t += dt;
  J.fx = J.fx.filter((f) => f.t < f.h.dur);
  for (const n of J.num) n.t += dt;
  J.num = J.num.filter((n) => n.t < 0.7);
  if ((tAviso -= dt) <= 0) $("aviso").classList.remove("ver");
  const k = 1 - Math.exp(-dt * 7);
  J.camX += (J.x - J.camX) * k; J.camY += (J.y - 16 - J.camY) * k;
  if (J.porSubir && vivo && modo === "juego") subir();
}

// ---------------------------------------------------------------- dibujo
const cuadro = (h, t, loop = true) => (loop ? Math.floor(t * h.fps) % h.n : Math.min(h.n - 1, Math.floor(t * h.fps)));
const CIFRAS = ["111101101101111", "010110010010111", "110001010100111", "110001010001110", "101101111001001", "111100110001110", "011100111101111", "111001010010010", "111101111101111", "111101111001110"];
function cifra(n, x, y, color) {
  x = Math.round(x - n.length * 2); y = Math.round(y);
  for (const [c, ox, oy] of [["#120d18", 1, 1], [color, 0, 0]]) {
    g.fillStyle = c;
    for (let k = 0; k < n.length; k++) { const b = CIFRAS[n[k]]; for (let i = 0; i < 15; i++) if (b[i] === "1") g.fillRect(x + k * 4 + (i % 3) + ox, y + ((i / 3) | 0) + oy, 1, 1); }
  }
}
function sombra(x, y, r) { g.fillStyle = "rgba(10,8,24,.38)"; const h = Math.max(1, Math.round(r * 0.32)); for (let j = -h; j <= h; j++) { const w = Math.round(r * Math.sqrt(1 - (j / (h + 0.5)) ** 2)); g.fillRect(x - w, y + j, w * 2, 1); } }

function dibujar() {
  const tx = J.temblor ? al(-J.temblor, J.temblor) : 0, ty = J.temblor ? al(-J.temblor, J.temblor) : 0;
  const cx = Math.round(J.camX - W / 2 + tx), cy = Math.round(J.camY - A / 2 + ty), t = J.t;
  suelo(g, cx, cy, W, A);
  const S = [], luz = [], ve = (x, y, m) => x > cx - m && x < cx + W + m && y > cy - m && y < cy + A + m;
  const L = (h, i, x, y, flip, esc, rot) => luz.push([h, i, x, y, flip, esc, rot]);
  const pon = (y, fn) => S.push([y, fn]);

  for (const f of J.fx) if (f.suelo) { const i = cuadro(f.h, f.t, false); pinta(g, f.h, "cCol", i, f.x - cx, f.y - cy); L(f.h, i, f.x - cx, f.y - cy); }
  adornos(cx - 40, cy - 10, cx + W + 40, cy + A + 100, (a, x, y) => { sombra(x - cx, y - cy - 1, a.r + 5); pon(y, () => g.drawImage(a.c, x - cx + a.ox, y - cy + a.oy)); });
  for (const c of J.cosas) if (ve(c.x, c.y, 30)) { const i = cuadro(H[c.q], c.t); pon(c.y, () => pinta(g, H[c.q], "cCol", i, c.x - cx, c.y - cy + 6)); L(H[c.q], i, c.x - cx, c.y - cy + 6); }
  { // la hoguera se achica con el fuego
    const i = cuadro(H.hoguera, t), k = J.fuego > 0 ? 0.55 + J.fuego * 0.0065 : 0;
    if (ve(0, 0, 90)) {
      sombra(-cx, -cy, 24);
      pon(2, () => {
        if (k) pinta(g, H.hoguera, "cCol", i, -cx, -cy, false, k > 0.9 ? 1 : k);
        else { g.fillStyle = "#2a1a1c"; g.fillRect(-cx - 13, -cy - 4, 26, 5); g.fillStyle = "#6a4029"; g.fillRect(-cx - 12, -cy - 3, 24, 2); g.fillStyle = "#c9281f"; g.fillRect(-cx - 4, -cy - 5, 2, 1); g.fillRect(-cx + 3, -cy - 5, 1, 1); }
      });
      if (k) L(H.hoguera, i, -cx, -cy, false, k > 0.9 ? 1 : k);
    }
  }
  for (const e of J.en) if (ve(e.x, e.y, 60 * e.esc)) {
    const i = cuadro(e.h, e.t), x = e.x - cx, y = e.y - cy;
    if (!e.vuela || e.tipo === "murcielago") sombra(Math.round(x), Math.round(e.tipo === "murcielago" ? y + 18 : y - 1), e.r - 1);
    pon(e.y, () => {
      pinta(g, e.h, e.flash > 0 ? "blanco" : "cCol", i, x, y, e.flip, e.esc);
      if (e.frio > 0 && e.flash <= 0) { g.globalAlpha = 0.45; pinta(g, e.h, "hielo", i, x, y, e.flip, e.esc); g.globalAlpha = 1; }
    });
    L(e.h, i, x, y, e.flip, e.esc);
  }
  if (J.vida > 0) {
    const h = J.anda ? H.heroe.corre : H.heroe.quieto, i = cuadro(h, t);
    sombra(Math.round(J.x - cx), Math.round(J.y - cy) - 1, 10);
    if (!(J.inv > 0 && J.inv < 0.6 && (t * 16) & 1)) pon(J.y, () => pinta(g, h, J.inv > 0.6 ? "blanco" : "cCol", i, J.x - cx, J.y - cy, J.mira < 0));
  }
  S.sort((a, b) => a[0] - b[0]);
  for (const s of S) s[1]();

  // noche
  const pal = quieto ? 0 : Math.sin(t * 9) * 2 + Math.sin(t * 23) * 1.5, luces = [[J.x - cx, J.y - cy - 16, 100, "#8a7a6a"]];
  if (J.fuego > 0) luces.push([-cx, -cy - 12, radioFuego() * 1.75 + pal, "#ffb060"]);
  for (const b of J.tiros) if (b.h === H.bola) luces.push([b.x - cx, b.y - cy - 18, 54, "#a06030"]);
  noche(g, W, A, luces);
  if (J.fuego > 0) { // borde del calor
    const r = radioFuego(); g.fillStyle = "#ffb060";
    for (let i = 0; i < 72; i++) { const a = (i / 72) * TAU + t * 0.08; g.globalAlpha = i % 3 ? 0.25 : 0.6; g.fillRect(Math.round(Math.cos(a) * r - cx), Math.round((Math.sin(a) * r) / 1.25 - cy), 1, 1); }
    g.globalAlpha = 1;
  }

  // hechizos: brillan por encima de la noche
  const enc = (h, i, x, y, flip, esc, rot) => { pinta(g, h, "cCol", i, x, y, flip, esc, rot); L(h, i, x, y, flip, esc, rot); };
  for (const b of J.tiros) enc(b.h, cuadro(b.h, b.t), b.x - cx, b.y - cy - 18, false, 1, b.rot);
  for (const b of J.malos) enc(H.disparo, cuadro(H.disparo, b.t), b.x - cx, b.y - cy - 18, false, 1, b.rot);
  if (J.armas.orbes && J.vida > 0) { const c = ARMAS.orbes.cuantas(J.armas.orbes); for (let i = 0; i < c; i++) { const [x, y] = orbe(i, c, ARMAS.orbes.radio()); enc(H.orbe, cuadro(H.orbe, t + i * 0.3), x - cx, y - cy + 32); } }
  for (const f of J.fx) {
    if (f.suelo) continue;
    const i = cuadro(f.h, f.t, false), x = (f.sigue ? J.x : f.x) - cx, y = (f.sigue ? J.y : f.y) - cy;
    enc(f.h, i, x, y, false, f.esc ?? 1);
  }
  g.globalCompositeOperation = "lighter";
  for (const l of luz) pinta(g, l[0], "cLuz", l[1], l[2], l[3], l[4], l[5], l[6]);
  g.globalCompositeOperation = "source-over";

  for (const n of J.num) cifra(n.n, n.x - cx, n.y - cy - 16 * (1 - (1 - n.t / 0.7) ** 2), n.color);
  // flecha hacia la hoguera cuando queda fuera de la vista
  if (modo !== "inicio" && !(cx < -8 && cy < -8 && cx + W > 8 && cy + A > 20)) {
    const a = Math.atan2(-J.y, -J.x), k = Math.min((W / 2 - 22) / Math.abs(Math.cos(a) || 1e-6), (A / 2 - 40) / Math.abs(Math.sin(a) || 1e-6));
    g.save(); g.translate(Math.round(W / 2 + Math.cos(a) * k), Math.round(A / 2 + Math.sin(a) * k)); g.rotate(a);
    for (const [c, m] of [["#120d18", 2], [J.brasas || J.fuego < 25 ? "#ffd34a" : "#ff8a2a", 0]]) { g.fillStyle = c; for (let i = 0; i < 8 + m; i++) g.fillRect(6 + m - i, -i, 2, i * 2 + 1); }
    g.restore();
  }
}

// ---------------------------------------------------------------- interfaz
const puestos = {};
function texto(id, v) { if (puestos[id] !== v) { puestos[id] = v; $(id).textContent = v; } }
const barra = (el, k) => { el.style.transform = `scaleX(${tope(k, 0, 1).toFixed(3)})`; };
const B = { xp: $("xp").firstElementChild, vida: $("vida").firstElementChild, fuego: $("fuego").firstElementChild, jefe: $("jefe").querySelector("i") };
const reloj = (s) => `${(s / 60) | 0}:${String((s % 60) | 0).padStart(2, "0")}`;
function hud() {
  barra(B.xp, J.xp / xpPara(J.nivel)); barra(B.vida, J.vida / J.vidaMax); barra(B.fuego, J.fuego / 100);
  texto("tvida", `${Math.ceil(J.vida)}/${J.vidaMax}`); texto("tbrasas", J.brasas ? `+${J.brasas} brasa${J.brasas > 1 ? "s" : ""}` : J.fuego <= 0 ? "apagada" : "");
  texto("tola", `Oleada ${J.ola + 1}${J.infinito ? "" : "/10"}`); texto("treloj", reloj(J.t)); texto("tnivel", `Nivel ${J.nivel}`);
  $("jefe").hidden = !J.jefe;
  if (J.jefe) { barra(B.jefe, J.jefe.hp / J.jefe.hpMax); $("jefe").firstElementChild.textContent = J.jefe.nombre; }
}
function icono(nombre, i = 0) {
  const c = document.createElement("canvas"), h = H[nombre], x = c.getContext("2d"), q = h.col[i % h.n] ?? h.col.find(Boolean);
  const lado = Math.min(112, Math.max(34, q.w, q.h) + 6);
  c.width = c.height = lado; c.setAttribute("aria-hidden", "true");
  const dx = lado / 2 - (q.ox + q.w / 2), dy = lado / 2 - (q.oy + q.h / 2);
  x.fillStyle = "#120d18"; x.fillRect(0, 0, lado, lado);
  pinta(x, h, "cCol", i % h.n, dx, dy); x.globalCompositeOperation = "lighter"; pinta(x, h, "cLuz", i % h.n, dx, dy);
  return c;
}
function verArmas() {
  $("armas").replaceChildren(...Object.entries(J.armas).map(([k, n]) => {
    const d = document.createElement("div"), b = document.createElement("b");
    b.textContent = n; d.title = ARMAS[k].nombre; d.append(icono(ARMAS[k].icono, ARMAS[k].ic), b);
    return d;
  }));
}
function capa(id) { for (const k of ["inicio", "subir", "pausa", "final"]) $(k).hidden = k !== id; $("hud").hidden = id === "inicio"; }

function mejora(a, n) {
  const m = ["Más daño"], sube = (f) => a[f] && a[f](n + 1) > a[f](n);
  if (sube("cuantas")) m.push("uno más a la vez");
  if (sube("radio")) m.push("más alcance");
  if (a.cd(n + 1) < a.cd(n)) m.push("más seguido");
  return (m.length > 1 ? m.slice(0, -1).join(", ") + " y " + m.at(-1) : m[0]) + ".";
}
function opciones() {
  const o = [], llenas = Object.keys(J.armas).length >= MAX_ARMAS;
  for (const [k, a] of Object.entries(ARMAS)) { const n = J.armas[k] ?? 0; if (n < TOPE_ARMA && (n || !llenas)) o.push({ peso: n ? 1.3 : 1.5, nombre: a.nombre, sub: n ? `Nivel ${n + 1}` : "¡Nuevo!", texto: n ? mejora(a, n) : a.texto, icono: [a.icono, a.ic], fn: () => { J.armas[k] = n + 1; verArmas(); } }); }
  for (const [k, a] of Object.entries(PASIVAS)) { const n = pas(k); if (n < TOPE_PASIVA) o.push({ peso: 0.9, nombre: a.nombre, sub: `Nivel ${n + 1}`, texto: a.texto, icono: [a.icono, 0], fn: () => { J.pas[k] = n + 1; if (k === "vida") { J.vidaMax += 20; curar(20); } } }); }
  const r = [];
  while (r.length < 3 && o.length) { let s = o.reduce((a, b) => a + b.peso, 0) * Math.random(), i = 0; while (i < o.length - 1 && (s -= o[i].peso) > 0) i++; r.push(o.splice(i, 1)[0]); }
  if (!r.length) r.push({ nombre: "Un respiro", sub: "Todo al máximo", texto: "Recuperas 40 de vida.", icono: ["corazon", 0], fn: () => curar(40) });
  return r;
}
function subir() {
  modo = "subir"; soltar(); suena("nivel");
  $("cartas").replaceChildren(...opciones().map((o) => {
    const b = document.createElement("button"), n = document.createElement("b"), e = document.createElement("em"), s = document.createElement("span");
    b.className = "carta"; n.textContent = o.nombre; e.textContent = o.sub; s.textContent = o.texto;
    b.append(icono(...o.icono), n, e, s);
    b.onclick = () => { if (modo !== "subir") return; o.fn(); suena("elegir"); J.porSubir--; J.inv = Math.max(J.inv, 0.5); if (J.porSubir) subir(); else { modo = "juego"; capa(null); } };
    return b;
  }));
  capa("subir");
}
function pausar() { modo = "pausa"; soltar(); capa("pausa"); $("seguir").focus({ preventScroll: true }); }
function seguir() { modo = "juego"; capa(null); encender(); }
function empezar() { encender(); J = nueva(); modo = "juego"; capa(null); verArmas(); hud(); anunciaOla(); }
function marca() {
  let r = 0; try { r = +localStorage.getItem("hoguera-record") || 0; if (J.ola + 1 > r) localStorage.setItem("hoguera-record", J.ola + 1); } catch {}
  return J.ola + 1 > r && r > 0 ? " ¡Es tu mejor marca!" : "";
}
function acabar(titulo, frase, gano) {
  modo = "final"; soltar(); const f = $("final");
  f.children[0].textContent = titulo; f.children[1].textContent = `${frase} ${J.muertes} monstruos vencidos en ${reloj(J.t)}, nivel ${J.nivel}.${marca()}`;
  $("infinito").hidden = !gano; hud(); capa("final"); $("otra").focus({ preventScroll: true });
}
const perder = () => acabar("La noche te alcanzó", `Llegaste a la oleada ${J.ola + 1}.`, false);
const ganar = () => { suena("ganar"); acabar("¡Amaneció!", "La hoguera sigue viva.", true); };
function cambiarMudo() { silenciar(!estaMudo()); $("ondas").style.opacity = estaMudo() ? 0 : 1; $("bmudo").setAttribute("aria-label", estaMudo() ? "Activar sonido" : "Silenciar"); }
$("ondas").style.opacity = estaMudo() ? 0 : 1;
$("jugar").onclick = $("otra").onclick = $("dejar").onclick = empezar;
$("seguir").onclick = seguir; $("bpausa").onclick = () => modo === "juego" && pausar();
$("bmudo").onclick = (e) => { cambiarMudo(); e.currentTarget.blur(); };
$("infinito").onclick = () => { J.infinito = true; modo = "juego"; capa(null); siguiente(); };

// ---------------------------------------------------------------- arranque
let antes = 0;
function ciclo(ms) {
  requestAnimationFrame(ciclo);
  const dt = Math.min(0.05, (ms - antes) / 1000 || 0); antes = ms;
  if (modo === "juego") { paso(dt); hud(); }
  else if (modo === "inicio") { J.t += dt; J.camY = Math.max(-26, 0); J.camX = 0; }
  if (modo !== "carga") dibujar();
}
async function cargarTodo() {
  prepararMundo();
  const ks = Object.keys(EFECTOS), b = $("jugar"), respiro = () => new Promise((r) => setTimeout(r));
  const mods = await Promise.all(ks.map(cargar));
  H.heroe = hornearHeroe();
  for (let i = 0; i < ks.length; i++) { H[ks[i]] = hornear(mods[i], EFECTOS[ks[i]][1]); b.textContent = `Encendiendo… ${Math.round(((i + 1) / ks.length) * 100)}%`; await respiro(); }
  J = nueva(); J.x = 34; J.mira = -1; modo = "inicio";
  let r = 0; try { r = +localStorage.getItem("hoguera-record") || 0; } catch {}
  if (r) $("record").textContent = `Tu mejor marca: oleada ${r}. `;
  b.disabled = false; b.textContent = "Jugar"; b.focus({ preventScroll: true });
}
requestAnimationFrame(ciclo);
cargarTodo().catch((e) => { console.error(e); $("jugar").textContent = "No se pudo cargar. Recarga la página."; });

// para las pruebas automáticas
export const prueba = { get J() { return J; }, set J(v) { J = v; }, get modo() { return modo; }, H, paso, crear, empezar, siguiente, verArmas, dibujar };
