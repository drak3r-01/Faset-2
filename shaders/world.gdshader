// Décor : texture projetée en coordonnées monde (aucun dépliage UV à faire),
// neige déposée sur les faces tournées vers le haut, balancement au vent.
// COLOR.rgb = teinte, COLOR.a = rigidité (1 = immobile, 0 = se balance).
shader_type spatial;

global uniform vec3 wind;
global uniform float game_time;
global uniform float snow_cover;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);  // teinte du climat (Biome, « tones »)
uniform float tiling = 0.4;
uniform float rough = 0.85;
uniform float snow = 1.0;
uniform float bump = 0.7;
uniform float ice = 0.0;
uniform float lighten = 0.0;  // glace épaisse des icebergs, plus claire que le lac

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = MODEL_NORMAL_MATRIX * NORMAL;
	float sway = 1.0 - COLOR.a;
	if (sway > 0.0) {
		float phase = dot(wpos.xz, vec2(0.35, 0.27)) + game_time * (1.2 + length(wind) * 0.25);
		VERTEX += (wind * 0.035 * (0.6 + sin(phase)) + vec3(sin(phase * 1.7), 0.0, cos(phase * 1.3)) * 0.02) * sway;
	}
}

void fragment() {
	vec3 n = normalize(wnorm);
	vec3 w = pow(abs(n), vec3(6.0));
	w /= w.x + w.y + w.z;
	vec2 ux = vec2(wpos.z, -wpos.y) * tiling;
	// sur un toit, les rangées suivent la pente quelle que soit l'orientation
	bool across = abs(n.x) > abs(n.z) + 0.2;
	float down = (across ? n.x : n.z + 0.2) < 0.0 ? -1.0 : 1.0;
	vec2 uy = (across ? vec2(wpos.z, wpos.x * down) : vec2(wpos.x, wpos.z * down)) * tiling;
	vec2 uz = vec2(wpos.x, -wpos.y) * tiling;
	vec3 col = texture(albedo_tex, ux).rgb * w.x + texture(albedo_tex, uy).rgb * w.y + texture(albedo_tex, uz).rgb * w.z;
	vec2 nx = texture(normal_tex, ux).xy * 2.0 - 1.0;
	vec2 ny = texture(normal_tex, uy).xy * 2.0 - 1.0;
	vec2 nz = texture(normal_tex, uz).xy * 2.0 - 1.0;
	vec3 wn = normalize(n + bump * (vec3(0.0, nx.y, nx.x) * w.x + (across ? vec3(-ny.y * down, 0.0, ny.x) : vec3(ny.x, 0.0, -ny.y * down)) * w.y + vec3(nz.x, nz.y, 0.0) * w.z));

	col = mix(col, vec3(0.5, 0.78, 0.95), lighten);
	col *= COLOR.rgb * tint;
	float patchy = texture(noise_tex, wpos.xz * 0.21 + wpos.y * 0.13).r - 0.5;
	float s = smoothstep(0.5, 0.72, n.y + patchy * 0.55) * snow * snow_cover;
	col = mix(col, vec3(0.88, 0.93, 1.0), s);
	ALBEDO = col;
	ROUGHNESS = mix(rough, 0.8, s);
	SPECULAR = mix(0.4, 0.5, ice);
	// la glace laisse filtrer un peu de lumière bleue
	EMISSION = vec3(0.02, 0.09, 0.15) * ice * (1.0 - s) * (0.4 + pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(wn, n, s * 0.7), 0.0)).xyz);
}
