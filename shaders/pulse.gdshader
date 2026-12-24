// Enveloppe lumineuse (onde de choc, zone de givre, zone à tenir) : elle s'éclaire
// là où elle touche le décor, donc elle épouse n'importe quel relief.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(1.0);
uniform float power = 1.0;
uniform float width = 0.35;  // épaisseur du trait de contact, en mètres
uniform float wall = 0.0;  // 1 : parois visibles, plus claires en bas
global uniform float game_time;

void fragment() {
	float d = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 v = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, d) * 2.0 - 1.0, 1.0);
#else
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
#endif
	float gap = VERTEX.z - v.z / v.w;
	float line = smoothstep(width, 0.0, gap);
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 3.0);
	float n = texture(noise_tex, UV * vec2(4.0, 1.0) + vec2(game_time * 0.03, game_time * 0.09)).r;
	float haze = wall * pow(UV.y, 2.5) * (0.25 + 0.5 * n);
	ALBEDO = color * (1.6 + line);
	ALPHA = clamp((line * 0.9 + rim * 0.22 * (1.0 - wall) + haze) * power, 0.0, 1.0);
}
