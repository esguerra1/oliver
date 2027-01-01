shader_type canvas_item;
// Lluvia en tres planos: gotas finas al fondo, medias, y trazos largos cerca. De llovizna a tormenta cambian la cantidad,
// lo largas que son y cuánto las tumba el viento. Cada gota vive en el mundo: al caminar, no va pegada a la pantalla.

uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float slant = 0.2;
uniform vec2 world_offset = vec2(0.0);
uniform vec2 view_size = vec2(480.0, 270.0);
// Planos que se pintan: 2 con gráficos en Bajo.
uniform int planes = 3;
uniform vec4 tint : source_color = vec4(0.74, 0.88, 1.0, 1.0);

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13);
}

// Brillo de la gota que pasa por este píxel: la cabeza clara y la cola que se apaga.
float plane(vec2 world, vec2 cell, float speed, float size, float chance, float seed) {
	float x = floor(world.x - world.y * slant);
	float column = floor(x / cell.x);
	float mine = hash(vec2(column, seed));
	float y = world.y - TIME * speed * (0.85 + 0.3 * mine) + mine * 977.0;
	float row = mod(floor(y / cell.y), 509.0);
	float dice = hash(vec2(column + row * 37.0, seed + 5.0));
	float at = floor(dice / max(chance, 0.001) * cell.x);
	float tail = mod(y, cell.y) / size;
	return dice < chance && mod(x, cell.x) == at && tail < 1.0 ? 0.25 + 0.75 * tail : 0.0;
}

void fragment() {
	vec2 world = floor(UV * view_size) + world_offset - floor(view_size * 0.5);
	float strong = amount * amount;
	float wet = plane(world, vec2(13.0, 60.0), 330.0, 4.0 + 5.0 * amount, 0.25 + 0.55 * amount, 1.0) * 0.34;
	wet = max(wet, plane(world, vec2(19.0, 110.0), 460.0, 7.0 + 12.0 * amount, 0.16 + 0.6 * amount, 2.0) * 0.52);
	if (planes > 2) {
		wet = max(wet, plane(world, vec2(37.0, 210.0), 640.0, 14.0 + 26.0 * amount, 0.06 + 0.84 * strong, 3.0) * 0.72);
	}
	COLOR = vec4(tint.rgb, wet * smoothstep(0.0, 0.2, amount));
}
