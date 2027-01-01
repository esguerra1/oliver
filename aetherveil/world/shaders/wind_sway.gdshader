shader_type canvas_item;
// Inclina la planta entera hacia donde sopla, por filas de píxeles: el pie no se mueve y la copa es lo que más. Encima,
// la copa se agita por racimos, más cuanto más viento.
#include "res://world/shaders/wind.gdshaderinc"

// Píxeles vacíos bajo el pie (BELOW en WorldProp) y cuánto se dobla según su alto.
const float BELOW = 26.0;
const float FLEX = 0.10;
varying vec2 root;
varying vec4 tint;

void vertex() {
	tint = COLOR; // en fragment(), COLOR ya trae la textura multiplicada
	root = MODEL_MATRIX[3].xy;
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	float tall = size.y - BELOW;
	vec2 pixel = floor(UV * size);
	float height = clamp((tall - pixel.y) / tall, 0.0, 1.0);
	float air = blow(root.x + root.y * 0.25);
	float phase = root.x * 0.021 + root.y * 0.013;
	float bend = lean(air) * clamp(tall * FLEX, 3.0, 9.0) * pow(height, 1.5);
	// Cada racimo de hojas va un poco a su aire.
	vec2 tuft = floor(pixel / vec2(9.0, 6.0));
	float flutter = sin(clock * 3.1 + phase + tuft.x * 1.7 + tuft.y * 2.3) * height * (0.35 + 0.6 * abs(air));
	float shift = round(bend + flutter);
	// Un dibujo volteado también se dobla hacia donde sopla.
	float side = dFdx(UV.x) < 0.0 ? -1.0 : 1.0;
	COLOR = texture(TEXTURE, UV - vec2(shift * side * TEXTURE_PIXEL_SIZE.x, 0.0)) * tint;
}
