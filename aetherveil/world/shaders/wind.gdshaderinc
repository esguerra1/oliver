// El mismo viento que world/wind.gd: lo que sopla en una x del mapa.
uniform float wind = 0.1;
uniform float clock = 0.0;
const float REACH = 0.011;

float blow(float x) {
	float way = clamp(wind * 10.0, -1.0, 1.0);
	float front = 0.5 + 0.5 * sin(x * REACH * (wind < 0.0 ? -1.0 : 1.0) - clock);
	float mood = 0.65 + 0.35 * sin(clock * 0.37 + x * 0.004);
	return wind * 0.7 + way * (0.28 + 0.5 * abs(wind)) * front * front * mood;
}

// Cuánto se dobla con ese soplo, de -1 a 1: con poco ya se nota y con mucho no se parte.
float lean(float air) {
	return air / (0.5 + abs(air));
}
