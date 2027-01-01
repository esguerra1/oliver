// Luz en el agua, en la cuadrícula de píxeles: la red que dibuja el sol en el fondo y los destellos en cruz de la superficie.
// `sky` es assets/weather/sky.png: el azul trae la red, el rojo la deforma.

float water_hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13);
}

// 0 fuera, 1 en los hilos de luz; entre medias, su halo.
float water_net(sampler2D sky, vec2 px, float time) {
	vec2 bend = vec2(texture(sky, px / 230.0 + time * 0.011).r, texture(sky, px / 210.0 - time * 0.009).g) - 0.5;
	float net = texture(sky, px / vec2(150.0, 104.0) + bend * 0.22 + vec2(time * 0.006, 0.0)).b;
	return step(0.66, net) * 0.35 + step(0.86, net) * 0.65;
}

// Cruces que se abren y se cierran, cada una a su ritmo.
float water_sparkle(vec2 px, float time) {
	vec2 cell = floor(px / 22.0);
	float seed = water_hash(cell);
	float beat = sin(time * (0.7 + seed) + seed * 50.0);
	vec2 at = floor(vec2(4.0) + 14.0 * vec2(seed, fract(seed * 17.3)));
	vec2 gap = abs(mod(px, 22.0) - at);
	float arm = floor((beat - 0.72) * 11.0);
	return seed > 0.35 && beat > 0.72 && min(gap.x, gap.y) < 0.5 && max(gap.x, gap.y) <= arm ? 1.0 - max(gap.x, gap.y) * 0.22 : 0.0;
}
