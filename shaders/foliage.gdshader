// Végétation : cartes découpées, vent, lumière qui traverse les aiguilles.
// COLOR.r = souplesse (0 à la base, 1 au bout) ; couleur d'instance = teinte.
shader_type spatial;
render_mode cull_disabled, diffuse_burley;

global uniform vec3 wind;
global uniform float game_time;

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 base : source_color = vec3(1.0);
uniform float bend = 1.0;
uniform float under = 0.0;  // 1 : le revers est à l'ombre (branches de sapin)

varying vec3 tint;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float force = length(wind);
	float phase = dot(w.xz, vec2(0.31, 0.23)) + game_time * (1.3 + force * 0.22);
	vec3 push = wind * 0.028 * (0.7 + 0.5 * sin(phase)) + vec3(sin(phase * 2.3 + w.y), sin(phase * 2.9) * 0.6, cos(phase * 1.9)) * 0.025 * (1.0 + force * 0.12);
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * push) * COLOR.r * bend;
	tint = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	vec4 t = texture(tex, UV);
	t.rgb *= base;
	ALPHA = t.a * smoothstep(0.5, 2.4, length(VERTEX));  // s'efface contre la caméra : on n'est jamais aveuglé
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	// dessous des branches : sombre et sans neige
	ALBEDO = FRONT_FACING ? t.rgb * tint : mix(t.rgb, vec3(0.05, 0.12, 0.09), 0.8 * under);
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	BACKLIGHT = min(t.rgb, vec3(0.3, 0.45, 0.32)) * 0.4;
	// normale commune aux deux faces : le feuillage s'éclaire comme un volume
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
}
