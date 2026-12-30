shader_type canvas_item;
// Destellos horizontales sobre la máscara del agua, en la cuadrícula de píxeles. El color de fondo está en el suelo.

uniform vec4 glint : source_color = vec4(0.62, 0.92, 0.90, 0.55);
uniform vec4 ripple : source_color = vec4(0.30, 0.62, 0.68, 0.40);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
	float row = floor(px.y / 3.0);
	float x = px.x + sin(TIME * 0.7 + row * 1.7) * 5.0 + row * 13.0;
	float cell = floor(x / 19.0);
	float seed = hash(vec2(cell, row));
	float width = 6.0 * sin(TIME * (0.6 + seed) + seed * 40.0);
	bool on = mod(px.y, 3.0) < 1.0 && abs(mod(x, 19.0) - 9.5) < width && seed > 0.45;
	COLOR = vec4(on ? (seed > 0.86 ? glint : ripple) : vec4(0.0));
	COLOR.a *= texture(TEXTURE, UV).a;
}
