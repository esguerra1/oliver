shader_type canvas_item;
render_mode blend_premul_alpha;
// Todo lo que el cielo deja sobre el suelo, en una sola pasada por píxeles: sombras de nubes que cruzan, rayos de sol bajo,
// y bruma en escalones con tramado. Las nubes y la bruma avanzan con `drift`, que se acumula fuera: así un cambio de viento
// no las hace saltar. El alfa premultiplicado deja oscurecer, aclarar y sumar luz a la vez.

uniform sampler2D sky : repeat_enable, filter_linear;
uniform vec2 world_offset = vec2(0.0);
uniform vec2 view_size = vec2(480.0, 270.0);
uniform vec2 drift = vec2(0.0);
// Nubes: cuánto cielo tapan y cuánto oscurecen.
uniform float cover : hint_range(0.0, 1.0) = 0.35;
uniform float shade : hint_range(0.0, 1.0) = 0.2;
uniform vec4 shade_color : source_color = vec4(0.03, 0.07, 0.16, 1.0);
// Rayos de sol.
uniform float beams : hint_range(0.0, 1.0) = 0.0;
uniform vec4 beam_color : source_color = vec4(1.0, 0.72, 0.38, 1.0);
uniform float slope = 0.6;
// Niebla del clima (`density`, más densa en los bordes) y bruma baja de la hora (`haze`, a jirones).
uniform float density : hint_range(0.0, 1.0) = 0.0;
uniform float haze : hint_range(0.0, 1.0) = 0.0;
uniform vec4 fog_color : source_color = vec4(1.0);
uniform vec4 haze_color : source_color = vec4(0.62, 0.84, 0.86, 1.0);
uniform float clear_radius = 78.0;

const float LEVELS = 10.0;
const mat4 BAYER = mat4(
	vec4(0.03, 0.78, 0.22, 0.97), vec4(0.53, 0.28, 0.72, 0.47),
	vec4(0.16, 0.91, 0.09, 0.84), vec4(0.66, 0.41, 0.59, 0.34));

void fragment() {
	vec2 pixel = floor(UV * view_size);
	vec2 world = pixel + world_offset - floor(view_size * 0.5);
	float dither = BAYER[int(pixel.x) % 4][int(pixel.y) % 4];

	float cloud = texture(sky, (world - drift) / vec2(760.0, 520.0)).r * 0.78 + texture(sky, (world - drift * 1.3) / vec2(290.0, 210.0) + 0.37).r * 0.22;
	float edge = 1.0 - cover;
	// El borde, un escalón más claro: se lee como penumbra y no como mancha.
	float dark = (smoothstep(edge, edge + 0.012, cloud) * 0.5 + smoothstep(edge + 0.055, edge + 0.067, cloud) * 0.5) * shade;

	float across = world.x + world.y * slope;
	float ray = texture(sky, vec2(across / 560.0 + TIME * 0.0015, 0.31)).r * 0.6 + texture(sky, vec2(across / 190.0 - TIME * 0.004, 0.77)).r * 0.4;
	float along = texture(sky, world / 900.0 + 0.5).g;
	float light = (step(0.56, ray) * 0.55 + step(0.66, ray) * 0.45) * smoothstep(0.25, 0.8, along) * beams * (1.0 - dark * 2.0);

	float wisps = texture(sky, (world - drift * 0.7) / vec2(430.0, 240.0)).g;
	float rim = smoothstep(clear_radius, clear_radius * 2.7, length((pixel - view_size * 0.5) * vec2(0.85, 1.15)));
	float mist = clamp((wisps * 0.75 + 0.35) * mix(0.3, 1.0, rim), 0.0, 1.0) * density;
	// Junto al jugador, menos bruma: se tiene que leer.
	float low = smoothstep(0.52, 0.95, wisps) * haze * mix(0.45, 1.0, rim);
	mist = floor(mist * LEVELS + dither) / LEVELS;
	low = floor(low * LEVELS * 2.0 + dither) / (LEVELS * 2.0);

	vec3 color = shade_color.rgb * dark;
	float cut = 1.0 - dark;
	color = color * (1.0 - low) + haze_color.rgb * low;
	cut *= 1.0 - low;
	color = color * (1.0 - mist) + fog_color.rgb * mist;
	cut *= 1.0 - mist;
	COLOR = vec4(color + beam_color.rgb * light, 1.0 - cut);
}
