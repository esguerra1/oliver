shader_type canvas_item;
// Destello de un color sobre el sprite y tramado: `dither` borra píxeles alternos (estelas, apariciones).
// Hojas de un solo canal (jefes): el rojo es el número del tono y los tonos van en `ink`. El 0 es transparente.
uniform bool inked = false;
uniform sampler2D ink : filter_nearest, repeat_disable;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
// Tinte cosmético: el brillo de cada píxel elige el tono de una rampa de tres.
uniform float skin : hint_range(0.0, 1.0) = 0.0;
uniform vec4 skin_dark : source_color = vec4(0.0);
uniform vec4 skin_mid : source_color = vec4(0.5);
uniform vec4 skin_light : source_color = vec4(1.0);
// Aspecto elegido: cambia tonos exactos de la hoja (piel y rasgo) por otros.
uniform bool dyed = false;
uniform vec3 dye_from[10];
uniform vec3 dye_to[10];
// Contorno claro alrededor del dibujo: tu personaje se distingue sobre cualquier suelo.
uniform vec4 rim : source_color = vec4(0.0);
// Luz de un golpe propio: tiñe solo los píxeles del borde.
uniform vec4 edge : source_color = vec4(0.0);
uniform float dither : hint_range(0.0, 1.0) = 0.0;

varying vec4 tone;

void vertex() {
	tone = COLOR;
}

// La textura se lee fuera: pasarla a una función hace que el motor se queje.
float solid(vec4 here) {
	return inked ? step(0.002, here.r) : here.a;
}

void fragment() {
	vec4 pixel = COLOR; // ya trae la textura
	if (inked) {
		pixel = texelFetch(ink, ivec2(int(texture(TEXTURE, UV).r * 255.0 + 0.5), 0), 0) * tone;
	}
	if (dyed && pixel.a > 0.5) {
		for (int i = 0; i < 10; i++) {
			vec3 gap = abs(pixel.rgb - dye_from[i]);
			if (gap.r + gap.g + gap.b < 0.006) {
				pixel.rgb = dye_to[i];
				break;
			}
		}
	}
	if (skin > 0.0) {
		float light = dot(pixel.rgb, vec3(0.3, 0.55, 0.15));
		vec3 ramp = light < 0.45 ? mix(skin_dark.rgb, skin_mid.rgb, light / 0.45) : mix(skin_mid.rgb, skin_light.rgb, (light - 0.45) / 0.55);
		pixel.rgb = mix(pixel.rgb, ramp, skin);
	}
	pixel.rgb = mix(pixel.rgb, tint.rgb, amount);
	if (rim.a > 0.0 && pixel.a < 0.1) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float near = max(max(solid(texture(TEXTURE, UV + vec2(px.x, 0.0))), solid(texture(TEXTURE, UV - vec2(px.x, 0.0)))),
				max(solid(texture(TEXTURE, UV + vec2(0.0, px.y))), solid(texture(TEXTURE, UV - vec2(0.0, px.y)))));
		if (near > 0.5) {
			pixel = rim;
		}
	}
	if (edge.a > 0.0 && pixel.a > 0.5) {
		vec2 px = TEXTURE_PIXEL_SIZE * 2.0;
		float around = min(min(solid(texture(TEXTURE, UV + vec2(px.x, 0.0))), solid(texture(TEXTURE, UV - vec2(px.x, 0.0)))),
				min(solid(texture(TEXTURE, UV + vec2(0.0, px.y))), solid(texture(TEXTURE, UV - vec2(0.0, px.y)))));
		if (around < 0.5) {
			pixel.rgb = mix(pixel.rgb, edge.rgb, edge.a);
		}
	}
	ivec2 cell = ivec2(UV / TEXTURE_PIXEL_SIZE) % 4;
	int index = cell.x + cell.y * 4;
	int bayer[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	if (float(bayer[index]) / 16.0 < dither) {
		pixel.a = 0.0;
	}
	COLOR = pixel;
}
