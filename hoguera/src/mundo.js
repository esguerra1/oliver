// El claro del bosque: suelo por trozos, árboles, piedras y la oscuridad de la noche.
const T = 256, CELDA = 92;
const azar = (x, y, s = 0) => {
  let h = Math.imul(x | 0, 374761393) ^ Math.imul(y | 0, 668265263) ^ Math.imul(s + 11, 1274126177);
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
};
const suave = (t) => t * t * (3 - 2 * t);
function ruido(x, y, s) {
  const X = Math.floor(x), Y = Math.floor(y), u = suave(x - X), v = suave(y - Y);
  const a = azar(X, Y, s), b = azar(X + 1, Y, s), c = azar(X, Y + 1, s), d = azar(X + 1, Y + 1, s);
  return a + (b - a) * u + (c - a + (a - b - c + d) * u) * v;
}
const u32 = (h) => { const n = parseInt(h.slice(1), 16); return ((255 << 24) | ((n & 255) << 16) | (n & 0xff00) | (n >> 16)) >>> 0; };
const HIERBA = ["#28503f", "#2f5d44", "#386b48", "#457a4c"].map(u32), TIERRA = ["#4c3f3f", "#5d4b44", "#6d5a4c"].map(u32);
const BRIZNA = ["#5a9152", "#6da75a"].map(u32), FLOR = ["#f4e6a0", "#e89ab8", "#a8c8f0"].map(u32);
const BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5].map((v) => (v + 0.5) / 16);

const trozos = new Map();
function trozo(cx, cy) {
  const k = cx + "," + cy;
  let c = trozos.get(k);
  if (c) return c;
  c = document.createElement("canvas"); c.width = c.height = T;
  const g = c.getContext("2d"), im = g.createImageData(T, T), D = new Uint32Array(im.data.buffer);
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
    const wx = cx * T + x, wy = cy * T + y, b = BAYER[((wy & 3) << 2) | (wx & 3)];
    const n = ruido(wx / 60, wy / 44, 1) * 0.7 + ruido(wx / 17, wy / 13, 2) * 0.3;
    const lejos = Math.hypot(wx, wy * 1.45), borde = lejos - 86 - ruido(wx / 14, wy / 11, 3) * 34;
    const senda = Math.abs(ruido(wx / 190, wy / 150, 7) - 0.5) * 100 - 2.4;
    const t = Math.min(borde / 14, senda + b * 1.4);
    D[y * T + x] = t < b * 0.9 ? TIERRA[Math.min(2, (n * 3 + b * 0.9 - 0.3) | 0) || 0] : HIERBA[Math.max(0, Math.min(3, (n * 5.2 - 1.1 + b * 0.8) | 0))];
  }
  const pon = (x, y, v) => { if (x >= 0 && y >= 0 && x < T && y < T) D[y * T + x] = v; };
  for (let i = 0; i < 300; i++) {
    const x = (azar(cx * 999 + i, cy, 4) * T) | 0, y = (azar(cx, cy * 999 + i, 5) * T) | 0, q = azar(i, cx * 31 + cy, 6);
    const fondo = D[y * T + x];
    if (TIERRA.includes(fondo)) { if (q < 0.25) { pon(x, y, u32("#8a7a6c")); pon(x + 1, y, u32("#75665c")); pon(x, y + 1, u32("#3a3034")); pon(x + 1, y + 1, u32("#3a3034")); } continue; }
    if (q < 0.9) { const v = BRIZNA[q < 0.55 ? 0 : 1]; pon(x, y, v); pon(x, y - 1, v); pon(x + 1, y - 2, v); pon(x - 2, y, v); pon(x - 2, y - 1, v); }
    else { const f = FLOR[(q * 1000) % 3 | 0]; pon(x, y - 2, f); pon(x - 1, y - 1, f); pon(x + 1, y - 1, f); pon(x, y, f); pon(x, y - 1, u32("#fffbe0")); pon(x, y + 1, BRIZNA[0]); }
  }
  g.putImageData(im, 0, 0);
  if (trozos.size > 60) trozos.delete(trozos.keys().next().value);
  trozos.set(k, c);
  return c;
}

export function suelo(g, cx, cy, W, H) {
  for (let y = Math.floor(cy / T); y * T < cy + H; y++)
    for (let x = Math.floor(cx / T); x * T < cx + W; x++) g.drawImage(trozo(x, y), x * T - cx, y * T - cy);
}

// ---- árboles y piedras
function pino(s) {
  const W = 58, H = 92, c = document.createElement("canvas"); c.width = W; c.height = H;
  const g = c.getContext("2d"), P = ["#10252c", "#17393a", "#205048", "#2f6a52", "#4a8a5c"], M = W >> 1;
  const px = (x, y, k) => { g.fillStyle = k; g.fillRect(x, y, 1, 1); };
  for (let y = H - 14; y < H - 2; y++) for (let x = -3; x <= 3; x++) px(M + x, y, Math.abs(x) === 3 ? "#120d18" : x < 0 ? "#7a5138" : "#4c3029");
  for (let k = 3; k >= 0; k--) {
    const y0 = 4 + k * 17, alto = 27, ancho = 11 + k * 5;
    for (let y = 0; y < alto; y++) {
      const w = Math.round((y / alto) * ancho + (azar(y, k, s) * 3 - 1) + (y % 7 > 4 ? 1 : -1));
      for (let x = -w; x <= w; x++) {
        const orilla = Math.abs(x) >= w || y === alto - 1, l = 0.62 - x / (ancho * 2.4) - (y / alto) * 0.5 + azar(x, y + k * 50, s) * 0.32;
        px(M + x, y0 + y, orilla ? P[0] : P[Math.max(1, Math.min(4, Math.round(l * 4.2)))]);
      }
    }
  }
  return { c, ox: -M, oy: -H + 3, r: 9 };
}
function piedra(s) {
  const W = 26, H = 20, c = document.createElement("canvas"); c.width = W; c.height = H;
  const g = c.getContext("2d"), P = ["#1a1826", "#3d3b52", "#585872", "#7c7f98", "#a4a9bc"], rx = 8 + azar(s, 1) * 4, ry = 6 + azar(s, 2) * 3;
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const dx = (x - 12.5) / rx, dy = (y - H + ry + 1) / ry, d = Math.hypot(dx, dy) + azar(x >> 2, y >> 2, s) * 0.12;
    if (d > 1.08) continue;
    g.fillStyle = d > 0.94 ? P[0] : P[Math.max(1, Math.min(4, Math.round(2.6 - dx * 1.1 - dy * 1.7 + azar(x, y, s) * 0.7)))];
    g.fillRect(x, y, 1, 1);
  }
  return { c, ox: -13, oy: -H + 3, r: 11 };
}
let ADORNOS;
export function prepararMundo() { ADORNOS = [pino(1), pino(2), pino(3), piedra(4), piedra(5)]; }

/** Visita los adornos de un rectángulo: fn(adorno, x, y). Siempre los mismos en el mismo sitio. */
export function adornos(x0, y0, x1, y1, fn) {
  for (let j = Math.floor(y0 / CELDA); j <= Math.floor(y1 / CELDA); j++)
    for (let i = Math.floor(x0 / CELDA); i <= Math.floor(x1 / CELDA); i++) {
      const q = azar(i, j, 20);
      if (q > 0.55) continue;
      const x = Math.round((i + 0.15 + azar(i, j, 21) * 0.7) * CELDA), y = Math.round((j + 0.15 + azar(i, j, 22) * 0.7) * CELDA);
      if (Math.hypot(x, y * 1.3) < 170) continue;
      fn(ADORNOS[q < 0.42 ? (q * 100 | 0) % 3 : 3 + ((q * 1000 | 0) % 2)], x, y);
    }
}

// ---- la noche: un velo que se multiplica, con halos de luz en escalones
const NOCHE = "#4b4f86";
const halos = new Map();
function halo(color) {
  let c = halos.get(color);
  if (c) return c;
  const R = 128, n = parseInt(color.slice(1), 16);
  c = document.createElement("canvas"); c.width = c.height = R * 2;
  const g = c.getContext("2d"), im = g.createImageData(R * 2, R * 2);
  for (let y = 0; y < R * 2; y++) for (let x = 0; x < R * 2; x++) {
    const d = Math.hypot(x + 0.5 - R, (y + 0.5 - R)) / R;
    if (d >= 1) continue;
    const v = Math.min(1, Math.floor((1 - d) * 1.5 * 8 + BAYER[((y & 3) << 2) | (x & 3)]) / 8), k = (y * R * 2 + x) * 4;
    im.data[k] = n >> 16; im.data[k + 1] = (n >> 8) & 255; im.data[k + 2] = n & 255; im.data[k + 3] = v * 255;
  }
  g.putImageData(im, 0, 0);
  halos.set(color, c);
  return c;
}
const velo = document.createElement("canvas"), gv = velo.getContext("2d");
/** luces: [[x, y, radio, color], ...] en píxeles de pantalla */
export function noche(g, W, H, luces) {
  if (velo.width !== W || velo.height !== H) { velo.width = W; velo.height = H; }
  gv.imageSmoothingEnabled = false;
  gv.globalCompositeOperation = "source-over";
  gv.fillStyle = NOCHE; gv.fillRect(0, 0, W, H);
  gv.globalCompositeOperation = "lighter";
  for (const [x, y, r, color] of luces) gv.drawImage(halo(color), Math.round(x - r), Math.round(y - r * 0.8), Math.round(r * 2), Math.round(r * 1.6));
  g.globalCompositeOperation = "multiply";
  g.drawImage(velo, 0, 0);
  g.globalCompositeOperation = "source-over";
}
