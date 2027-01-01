shader_type canvas_item;
// Agua poco profunda sobre la máscara de charcos (un píxel de máscara = 4 del juego): destellos, ondas y luz que se mueve.
// `shock` la electrifica: 0 en calma, hasta 0.5 avisa, 1 quema.

#include "res://world/shaders/water_light.gdshaderinc"

uniform sampler2D sky : repeat_enable, filter_linear;
uniform float shock : hint_range(0.0, 1.0) = 0.0;
uniform vec4 glint : source_color = vec4(0.82, 1.0, 0.96, 0.60);
uniform vec4 ripple : source_color = vec4(0.42, 0.82, 0.86, 0.34);
uniform vec4 spark : source_color = vec4(0.75, 0.96, 1.0, 1.0);

void fragment() {
	float mask = texture(TEXTURE, UV).a;
	vec2 px = floor(UV / TEXTURE_PIXEL_SIZE * 4.0 + 0.01);
	float row = floor(px.y / 4.0);
	float x = px.x + sin(TIME * 0.8 + row * 1.7) * 6.0 + row * 13.0;
	float cell = floor(x / 23.0);
	float seed = water_hash(vec2(cell, row));
	float wide = 7.0 * sin(TIME * (0.6 + seed) + seed * 40.0);
	bool on = mod(px.y, 4.0) < 1.0 && abs(mod(x, 23.0) - 11.5) < wide && seed > 0.5;
	vec4 tone = vec4(ripple.rgb, ripple.a * max(water_net(sky, px, TIME) * 0.8, on ? 1.0 : 0.0));
	tone = mix(tone, glint, water_sparkle(px, TIME));
	// Rayos que corren por el agua: dos ondas cruzadas que saltan de fase varias veces por segundo.
	float beat = floor(TIME * 14.0);
	float web = abs(sin(px.x * 0.071 + sin(px.y * 0.113 + beat * 1.9) * 1.7) + sin(px.y * 0.093 + sin(px.x * 0.087 - beat * 2.3) * 1.5));
	float live = step(web, 0.05 + 0.16 * shock) * step(0.01, shock);
	float pulse = 0.5 + 0.5 * sin(TIME * (8.0 + 14.0 * shock));
	tone = mix(tone, vec4(1.0, 0.92, 0.35, 0.10 + 0.16 * pulse), step(0.01, shock) * step(shock, 0.6) * (1.0 - tone.a));
	tone = mix(tone, vec4(0.30, 0.75, 1.0, 0.34 + 0.14 * pulse), step(0.6, shock) * (1.0 - tone.a));
	COLOR = mix(tone, spark, live);
	COLOR.a *= mask;
}
