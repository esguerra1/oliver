shader_type canvas_item;
// Niebla baja por píxeles: ruido en movimiento, en escalones y con tramado Bayer. Es más densa hacia
// los bordes, lo que reduce un poco el radio de visión sin tapar al jugador.

uniform float density : hint_range(0.0, 1.0) = 0.0;
uniform vec4 fog_color : source_color = vec4(1.0);
uniform float wind = 0.1;
uniform vec2 world_offset = vec2(0.0);
uniform vec2 view_size = vec2(480.0, 270.0);
uniform float clear_radius = 78.0;

const float LEVELS = 5.0;
const mat4 BAYER = mat4(
	vec4(0.03, 0.78, 0.22, 0.97), vec4(0.53, 0.28, 0.72, 0.47),
	vec4(0.16, 0.91, 0.09, 0.84), vec4(0.66, 0.41, 0.59, 0.34));

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 pixel = floor(UV * view_size);
	vec2 world = pixel + world_offset - floor(view_size * 0.5);
	vec2 drift = vec2(wind * 26.0, 3.0) * TIME;
	float cloud = noise((world - drift) / vec2(58.0, 34.0)) * 0.65 + noise((world - drift * 1.7) / vec2(23.0, 15.0)) * 0.35;
	float edge = smoothstep(clear_radius, clear_radius * 2.7, length((pixel - view_size * 0.5) * vec2(0.85, 1.15)));
	float amount = clamp((cloud * 0.75 + 0.35) * mix(0.3, 1.0, edge), 0.0, 1.0) * density;
	float dither = BAYER[int(pixel.x) % 4][int(pixel.y) % 4];
	COLOR = vec4(fog_color.rgb, floor(amount * LEVELS * 2.0 + dither) / (LEVELS * 2.0));
}
