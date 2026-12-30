// Prepara los sprites: reproduce una vez cada efecto de pixelfx y guarda sus cuadros recortados en
// atlas, uno de color y otro de luz (que se suma encima). Así caben cientos en pantalla.
import { createFrame, clearFrame, createFx, posed, hex } from "../vendor/pixelfx/src/core/index.js";

const ANCHO = 1024;

function lienzo(w, h) {
  const c = document.createElement("canvas");
  c.width = Math.max(1, w); c.height = Math.max(1, h);
  return c;
}

function recorte(buf, W, H, ox, oy) {
  let x0 = W, y0 = H, x1 = -1, y1 = -1;
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (buf[y * W + x]) {
    if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y;
  }
  if (x1 < 0) return null;
  const w = x1 - x0 + 1, h = y1 - y0 + 1, d = new Uint32Array(w * h);
  for (let y = 0; y < h; y++) d.set(buf.subarray((y + y0) * W + x0, (y + y0) * W + x0 + w), y * w);
  return { w, h, d, ox: x0 + ox, oy: y0 + oy };
}

function reduce(b, W, H) {
  const w = W >> 1, h = H >> 1, d = new Uint32Array(w * h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) d[y * w + x] = b[y * 2 * W + x * 2];
  return d;
}

function atlas(cuadros) {
  let x = 0, y = 0, fila = 0;
  for (const c of cuadros) {
    if (!c) continue;
    if (x + c.w > ANCHO) { x = 0; y += fila + 1; fila = 0; }
    c.x = x; c.y = y; x += c.w + 1; fila = Math.max(fila, c.h);
  }
  const cv = lienzo(ANCHO, y + fila), g = cv.getContext("2d");
  for (const c of cuadros) {
    if (!c) continue;
    g.putImageData(new ImageData(new Uint8ClampedArray(c.d.buffer), c.w, c.h), c.x, c.y);
    c.d = null;
  }
  return cv;
}

function silueta(cv, color) {
  const s = lienzo(cv.width, cv.height), g = s.getContext("2d");
  g.drawImage(cv, 0, 0);
  g.globalCompositeOperation = "source-in";
  g.fillStyle = color;
  g.fillRect(0, 0, s.width, s.height);
  return s;
}

/** d: { fps, desde, hasta, mitad (a medio tamaño), capa ("back" | "front"), golpe (true: silueta blanca y helada), ...opciones del efecto } */
export function hornear(mod, d = {}) {
  const { fps = 15, desde = 0, hasta = mod.meta.duration, capa, golpe, mitad, ...op } = d, M = mod.meta;
  const [W, H] = M.size, ox = -M.origin[0], oy = -M.origin[1], f = createFrame(W, H, ox, oy), fx = createFx(mod, op);
  const n = Math.max(1, Math.round((hasta - desde) * fps)), col = [], luz = [];
  if (desde) fx.update(desde);
  for (let i = 0; i < n; i++) {
    clearFrame(f);
    fx.draw(f, capa);
    const [C, L, w, h, x, y] = mitad ? [reduce(f.color, W, H), reduce(f.light, W, H), W >> 1, H >> 1, ox / 2, oy / 2] : [f.color, f.light, W, H, ox, oy];
    col.push(recorte(C, w, h, x, y));
    luz.push(recorte(L, w, h, x, y));
    fx.update(1 / fps);
  }
  return hoja(col, luz, fps, golpe);
}

function hoja(col, luz, fps, golpe) {
  const s = { n: col.length, fps, dur: col.length / fps, col, luz, cCol: atlas(col), cLuz: atlas(luz) };
  if (golpe) { s.blanco = silueta(s.cCol, "#fff"); s.hielo = silueta(s.cCol, "#8fdcff"); }
  return s;
}

/** Dibuja el cuadro i de una hoja con su ancla en (x, y). que: "cCol", "cLuz", "blanco" o "hielo". */
export function pinta(g, s, que, i, x, y, flip = false, esc = 1, rot = 0) {
  const c = (que === "cLuz" ? s.luz : s.col)[i];
  if (!c) return;
  if (!flip && esc === 1 && !rot) { g.drawImage(s[que], c.x, c.y, c.w, c.h, Math.round(x) + c.ox, Math.round(y) + c.oy, c.w, c.h); return; }
  g.save();
  g.translate(Math.round(x), Math.round(y));
  if (rot) g.rotate(rot);
  g.scale(flip ? -esc : esc, esc);
  g.drawImage(s[que], c.x, c.y, c.w, c.h, c.ox, c.oy, c.w, c.h);
  g.restore();
}

// ---- el héroe: el esqueleto de pixelfx, vestido con capucha, bufanda y botas
const R = (...c) => c.map((v) => hex(v) >>> 0);
const ROPA = {
  pelo: R("#f0a04a", "#c8692e", "#8f4224", "#5c2a20"),
  piel: R("#ffe0bd", "#f3bf93", "#cf8d68", "#a3644e"),
  tunica: R("#5fd0b4", "#2f9c90", "#1f6d73", "#174a58"),
  pantalon: R("#6a6388", "#4d476b", "#383352", "#29253f"),
  botas: R("#c98a52", "#94603a", "#6a4029", "#48291f"),
};
const TINTA = hex("#120d18") >>> 0, BUFANDA = R("#ffd34a", "#f28c28", "#b9501f");
const TONOS = new Map(["#e4e6ec", "#b6b9c3", "#868995", "#5c5e6a", "#6e707c", "#4b4d58", "#34353f", "#2a2b33"].map((c, i) => [hex(c) >>> 0, [0, 1, 2, 3, 1, 2, 3, 3][i]]));

function prenda(fila, col) {
  if (fila <= 7) return fila <= 2 || col <= 11 ? ROPA.pelo : ROPA.piel;
  if (fila <= 20) return ROPA.tunica;
  if (fila <= 24 && (col <= 9 || col >= 17)) return ROPA.piel;
  return fila >= 31 ? ROPA.botas : ROPA.pantalon;
}

function cuadroHeroe(pose, fase, corre) {
  const W = 56, H = 56, ox = -28, oy = -48, f = createFrame(W, H, ox, oy), p = posed(pose);
  const pon = (x, y, c) => { x -= ox; y -= oy; if (x >= 0 && y >= 0 && x < W && y < H) f.color[y * W + x] = c; };
  // bufanda al viento, detrás del cuerpo
  const cuello = -31 + (pose.crouch ?? 0), largo = corre ? 13 : 9;
  for (let i = 0; i < largo; i++) {
    const caida = corre ? i * 0.12 : i * 0.75, y = Math.round(cuello + caida + Math.sin(fase - i * 0.6) * (corre ? 1.6 : 0.8)), x = -3 - i + (pose.lean ?? 0) + (corre ? 0 : i >> 1);
    pon(x, y - 1, TINTA); pon(x, y + 3, TINTA);
    pon(x, y, BUFANDA[0]); pon(x, y + 1, BUFANDA[1]); pon(x, y + 2, BUFANDA[2]);
  }
  for (let i = 0; i < p.n; i++) {
    const s = p.src[i], fila = s < 0 ? 38 + p.ys[i] : (s / 24) | 0, col = s < 0 ? p.xs[i] + 12 : s % 24;
    let c = TINTA;
    if (!p.ink[i]) {
      const t = TONOS.get(p.color[i]);
      c = t === undefined ? BUFANDA[0] : prenda(fila, col)[t];
      if (fila === 8 || fila === 9) c = BUFANDA[t > 1 ? 2 : t === 1 ? 1 : 0] ?? BUFANDA[1];
      if (fila >= 3 && fila <= 4 && (col === 13 || col === 15)) c = TINTA;
    }
    pon(p.xs[i], p.ys[i], c);
  }
  return recorte(f.color, W, H, ox, oy);
}

export function hornearHeroe() {
  const corre = [], quieto = [];
  for (let i = 0; i < 8; i++) {
    const a = (i / 8) * Math.PI * 2, s = Math.sin(a), c = Math.cos(a);
    corre.push(cuadroHeroe({
      crouch: 2 + Math.abs(c) * 1.6, lean: 3,
      ffx: c * 8 + 1, ffy: -4 - Math.max(0, -s) * 5, fbx: -c * 8 + 1, fby: -4 - Math.max(0, s) * 5,
      fx: -c * 8, fy: -18 - Math.abs(c) * 2, bx: c * 8 + 2, by: -18 - Math.abs(c) * 2,
    }, a * 2, true));
    quieto.push(cuadroHeroe({ crouch: 1 + (i > 2 && i < 6 ? 1 : 0) }, a, false));
  }
  return { corre: hoja(corre, corre.map(() => null), 13, true), quieto: hoja(quieto, quieto.map(() => null), 7, true) };
}
