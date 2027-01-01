shader_type canvas_item;
// Hierba: cada mata se inclina desde el pie con el viento que le llega y se aparta de quien camina.
#include "res://world/shaders/wind.gdshaderinc"

// Hasta cuatro caminantes: dónde pisan. Lejos de todo si no hay.
uniform vec2 feet[4];
const float STEP = 15.0;

void vertex() {
	vec2 at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	float top = 1.0 - UV.y;
	float air = blow(at.x + at.y * 0.25);
	float bend = lean(air) * 5.0 + sin(clock * 3.4 + at.x * 0.19 + at.y * 0.11) * (0.6 + 0.9 * abs(air));
	for (int i = 0; i < 4; i++) {
		vec2 gap = at - feet[i];
		float near = max(0.0, 1.0 - length(gap * vec2(1.0, 1.6)) / STEP);
		bend += (gap.x < 0.0 ? -1.0 : 1.0) * near * 7.0;
	}
	VERTEX.x += round(bend) * top;
}
