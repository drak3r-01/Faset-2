// Voiles de brume : bruit qui défile, fondu en haut, en bas et au contact du décor.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 color : source_color = vec3(0.8, 0.88, 1.0);
uniform float strength = 1.0;
global uniform float game_time;

void fragment() {
	float drift = game_time * 0.006 * (1.3 - COLOR.r);
	vec2 p = vec2(UV.x, -UV.y * COLOR.g);  // même échelle dans les deux sens
	float n = texture(noise_tex, p * vec2(1.0, 1.6) + vec2(drift, 0.0)).b * 0.65
		+ texture(noise_tex, p * vec2(3.0, 4.0) + vec2(-drift * 1.7, drift)).r * 0.35;
	float a = smoothstep(0.95, 0.0, UV.y + (0.5 - n) * 0.8) * smoothstep(0.15, 0.6, n + 0.3 * (1.0 - UV.y));

	float depth = texture(depth_tex, SCREEN_UV).x;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 behind = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, depth) * 2.0 - 1.0, 1.0);
#else
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
#endif
	float gap = VERTEX.z - behind.z / behind.w;
	a *= clamp(gap / 5.0, 0.0, 1.0) * clamp(-VERTEX.z / 14.0 - 0.15, 0.0, 1.0);
	// vus d'en haut, les voiles se réduiraient à des cercles : ils s'effacent
	a *= smoothstep(0.55, 0.2, -(INV_VIEW_MATRIX * vec4(normalize(VERTEX), 0.0)).y);
	ALBEDO = color * (0.92 + n * 0.16);
	ALPHA = clamp(a * COLOR.r * strength, 0.0, 0.95);
}
