shader_type canvas_item;
// El suelo de un Santuario cambia a mitad del duelo: desde `center` crece una mancha de borde roto y, dentro, cada tono
// se cambia por el de otra rampa. Lo demás del mapa no se toca.
uniform vec2 center;              // en píxeles de la textura
uniform float radius = 0.0;
uniform vec2 middle;              // centro y medio tamaño de la sala
uniform vec2 half_size;
uniform float corner = 2.0;       // forma de la sala: 2 elipse, más alto más cuadrada
uniform vec3 ramp[5];
uniform vec3 edge : source_color;
uniform float low = 0.1;
uniform float high = 0.8;
uniform float ember = 0.0;        // las líneas más oscuras se encienden
uniform float veins = 0.0;        // donde lo oscuro es un campo entero, solo se encienden unas grietas finas

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 at = floor(UV / TEXTURE_PIXEL_SIZE);
	vec2 room = abs(at - middle) / half_size;
	float inside = pow(room.x, corner) + pow(room.y, corner);
	if (radius > 0.0 && inside < 1.0) {
		float far = length((at - center) * vec2(1.0, 1.25));
		float gap = radius - far + (noise(at / 15.0) - 0.5) * 46.0 + (noise(at / 5.0) - 0.5) * 12.0;
		gap = min(gap, (1.0 - inside) * 70.0 + (noise(at / 7.0) - 0.5) * 9.0);
		if (gap > 0.0) {
			float light = dot(COLOR.rgb, vec3(0.3, 0.55, 0.15));
			int tone = int(clamp((light - low) / (high - low), 0.0, 0.999) * 5.0);
			vec3 color = ramp[tone];
			if (ember > 0.0 && tone == 0) {
				float beat = 0.55 + 0.45 * sin(TIME * 1.6 + noise(at / 30.0) * 12.0);
				if (veins > 0.0) {
					float crack = abs(noise(at / 34.0) + 0.35 * noise(at / 11.0) - 0.68);
					beat = crack < 0.012 + 0.014 * floor(beat * 3.0) / 3.0 ? 1.0 : (crack < 0.055 ? 0.28 : 0.0);
				}
				color = mix(color, edge, ember * beat);
			}
			COLOR.rgb = gap < 2.5 ? edge : color;
		} else if (gap > -2.0) {
			COLOR.rgb *= 0.45;
		}
	}
}
