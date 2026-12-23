// Brouillard volumétrique hors de la zone de jeu, avec quelques nappes basses au milieu.
shader_type fog;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec2 half_size = vec2(60.0);
uniform float ground = 0.0;
global uniform float game_time;

void fog() {
	vec3 p = WORLD_POSITION;
	float edge = (length(p.xz / half_size) - 1.0) * min(half_size.x, half_size.y);
	vec2 flow = vec2(game_time * 0.0035, game_time * 0.0018);
	float n = texture(noise_tex, p.xz * 0.011 + flow).b * 0.6 + texture(noise_tex, p.xz * 0.034 - flow * 2.0 + p.y * 0.02).r * 0.4;
	float wall = smoothstep(-4.0, 45.0, edge) * smoothstep(0.25, 0.75, n + 0.15) * exp(-max(p.y - ground, 0.0) * 0.045);
	float low = smoothstep(0.5, 0.8, n) * exp(-abs(p.y - ground) * 0.7) * 0.25;
	DENSITY = wall * 0.075 + low * 0.05;
	ALBEDO = vec3(0.9, 0.95, 1.0);
}
