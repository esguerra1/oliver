shader_type canvas_item;
// Agua sobre su máscara: red de luz, ondas y destellos. El color de fondo está en el suelo.

#include "res://world/shaders/water_light.gdshaderinc"

uniform sampler2D sky : repeat_enable, filter_linear;
uniform vec4 glint : source_color = vec4(0.86, 1.0, 0.97, 0.95);
uniform vec4 ripple : source_color = vec4(0.52, 0.88, 0.90, 0.40);

void fragment() {
	vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
	float row = floor(px.y / 5.0);
	float x = px.x + sin(TIME * 0.7 + row * 1.7) * 5.0 + row * 13.0;
	float seed = water_hash(vec2(floor(x / 27.0), row));
	bool wave = mod(px.y, 5.0) < 1.0 && abs(mod(x, 27.0) - 13.5) < 7.0 * sin(TIME * (0.6 + seed) + seed * 40.0) && seed > 0.6;
	float net = water_net(sky, px, TIME);
	float spark = water_sparkle(px, TIME);
	vec4 tone = vec4(ripple.rgb, ripple.a * max(net, wave ? 0.9 : 0.0));
	COLOR = mix(tone, glint, spark);
	COLOR.a *= texture(TEXTURE, UV).a;
}
