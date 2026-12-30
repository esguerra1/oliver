shader_type canvas_item;
// Destello de un color sobre el sprite y tramado: `dither` borra píxeles alternos (estelas, apariciones).
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float dither : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 pixel = COLOR; // ya trae la textura
	pixel.rgb = mix(pixel.rgb, tint.rgb, amount);
	ivec2 cell = ivec2(UV / TEXTURE_PIXEL_SIZE) % 4;
	int index = cell.x + cell.y * 4;
	int bayer[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	if (float(bayer[index]) / 16.0 < dither) {
		pixel.a = 0.0;
	}
	COLOR = pixel;
}
