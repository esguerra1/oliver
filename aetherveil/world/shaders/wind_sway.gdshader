shader_type canvas_item;
// Mece la planta por filas de píxeles enteros: la base no se mueve y cada objeto lleva su propia fase.

uniform float wind = 0.1;
uniform float amplitude = 2.5;
varying float phase;
varying vec4 tint;

void vertex() {
	tint = COLOR; // en fragment(), COLOR ya trae la textura multiplicada
	phase = MODEL_MATRIX[3].x * 0.021 + MODEL_MATRIX[3].y * 0.013;
}

void fragment() {
	float height = 1.0 - UV.y;
	float gust = sin(TIME * (1.1 + wind * 2.0) + phase) * 0.7 + sin(TIME * 2.7 + phase * 2.3) * 0.3;
	float shift = round((gust + wind * 0.8) * height * height * amplitude * (0.35 + wind));
	COLOR = texture(TEXTURE, UV - vec2(shift * TEXTURE_PIXEL_SIZE.x, 0.0)) * tint;
}
