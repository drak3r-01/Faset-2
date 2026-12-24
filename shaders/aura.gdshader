// Halo sur un personnage : pouvoir actif (doré) ou ralenti par le givre (bleu).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

uniform vec3 color : source_color = vec3(1.0);
global uniform float game_time;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = color * (0.12 + rim * 1.3) * (0.8 + 0.2 * sin(game_time * 9.0));
	ALPHA = clamp(0.1 + rim, 0.0, 1.0);
}
