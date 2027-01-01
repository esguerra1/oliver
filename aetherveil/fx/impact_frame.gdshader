shader_type canvas_item;
// Un instante en blanco y negro con líneas de velocidad hacia el golpe.
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform vec2 focus = vec2(0.5);
uniform float aspect = 1.77;
uniform bool flip = false;

float hash(float n) { return fract(sin(n * 91.345) * 47453.5453); }

void fragment() {
	float light = dot(texture(screen, SCREEN_UV).rgb, vec3(0.3, 0.55, 0.15));
	float ink = step(0.36, light);
	vec2 way = (SCREEN_UV - focus) * vec2(aspect, 1.0);
	float far = length(way);
	float ray = floor((atan(way.y, way.x) + PI) * 22.0);
	float line = step(0.62, hash(ray)) * step(0.30 + 0.35 * hash(ray + 7.0), far);
	ink = mix(ink, 1.0 - step(0.5, hash(ray + 3.0)), line);
	COLOR = vec4(vec3(flip ? 1.0 - ink : ink), 1.0);
}
