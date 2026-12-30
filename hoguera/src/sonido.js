// Sonidos hechos con osciladores y ruido, sin archivos.
let ac, sal, ruido, mudo = false;
const ultimo = {};
try { mudo = localStorage.getItem("hoguera-mudo") === "1"; } catch {}
export const estaMudo = () => mudo;
export function silenciar(v) { mudo = v; if (sal) sal.gain.value = v ? 0 : 0.32; try { localStorage.setItem("hoguera-mudo", v ? "1" : "0"); } catch {} }
export function encender() {
  try {
    if (!ac) {
      ac = new (window.AudioContext || window.webkitAudioContext)();
      sal = ac.createGain(); sal.gain.value = mudo ? 0 : 0.32; sal.connect(ac.destination);
      ruido = ac.createBuffer(1, ac.sampleRate, ac.sampleRate);
      const d = ruido.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
    }
    if (ac.state === "suspended") ac.resume().catch(() => {});
  } catch {}
}
function tono(tipo, f0, f1, dur, vol, tarde = 0) {
  const t = ac.currentTime + tarde, o = ac.createOscillator(), g = ac.createGain();
  o.type = tipo; o.frequency.setValueAtTime(f0, t); o.frequency.exponentialRampToValueAtTime(f1, t + dur);
  g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.001, t + dur);
  o.connect(g).connect(sal); o.start(t); o.stop(t + dur);
}
function soplo(f0, f1, dur, vol, tipo = "lowpass") {
  const t = ac.currentTime, s = ac.createBufferSource(), b = ac.createBiquadFilter(), g = ac.createGain();
  s.buffer = ruido; s.loop = true; b.type = tipo; b.frequency.setValueAtTime(f0, t); b.frequency.exponentialRampToValueAtTime(f1, t + dur);
  g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.001, t + dur);
  s.connect(b).connect(g).connect(sal); s.start(t); s.stop(t + dur);
}
const S = {
  bola: () => soplo(1800, 300, 0.22, 0.25), explosion: () => { soplo(900, 60, 0.4, 0.5); tono("sine", 110, 38, 0.3, 0.5); },
  tajo: () => soplo(900, 4200, 0.14, 0.22, "bandpass"), rayo: () => { soplo(5000, 200, 0.5, 0.45); tono("sawtooth", 900, 60, 0.18, 0.18); },
  nova: () => { tono("triangle", 1400, 320, 0.5, 0.25); soplo(6000, 1500, 0.5, 0.15, "highpass"); }, lanza: () => tono("triangle", 1900, 700, 0.16, 0.18),
  meteoro: () => { soplo(500, 40, 0.9, 0.9); tono("sine", 90, 28, 0.7, 0.8); }, golpe: () => tono("square", 240, 110, 0.06, 0.09),
  muerte: () => tono("square", 320, 70, 0.12, 0.1), gema: () => tono("square", 900 + Math.random() * 300, 1500, 0.07, 0.07),
  dano: () => { tono("sawtooth", 200, 60, 0.2, 0.35); soplo(700, 100, 0.15, 0.3); }, cura: () => [523, 659, 784].forEach((f, i) => tono("triangle", f, f, 0.16, 0.2, i * 0.07)),
  brasa: () => { soplo(400, 1600, 0.4, 0.3); tono("triangle", 300, 600, 0.3, 0.2); }, nivel: () => [523, 659, 784, 1047].forEach((f, i) => tono("square", f, f, 0.16, 0.12, i * 0.08)),
  elegir: () => { tono("square", 660, 660, 0.07, 0.12); tono("square", 990, 990, 0.12, 0.12, 0.07); }, jefe: () => [98, 92, 82].forEach((f, i) => tono("sawtooth", f, f * 0.9, 0.5, 0.35, i * 0.35)),
  oleada: () => [330, 440].forEach((f, i) => tono("triangle", f, f, 0.35, 0.25, i * 0.18)), fin: () => [392, 330, 262, 196].forEach((f, i) => tono("triangle", f, f, 0.4, 0.3, i * 0.24)),
  ganar: () => [523, 659, 784, 1047, 784, 1047].forEach((f, i) => tono("square", f, f, 0.24, 0.14, i * 0.14)),
};
export function suena(n, cada = 0.05) {
  if (!ac || mudo || ac.state !== "running") return;
  if (ac.currentTime - (ultimo[n] ?? -9) < cada) return;
  ultimo[n] = ac.currentTime;
  S[n]();
}
