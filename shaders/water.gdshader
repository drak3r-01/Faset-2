// Eau : houle, vaguelettes, transparence selon la profondeur, réfraction,
// écume au bord et reflets de la scène par lancer de rayons à l'écran.
shader_type spatial;
render_mode cull_disabled, depth_draw_always, specular_schlick_ggx;

global uniform vec3 wind;
global uniform float game_time;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D waves_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 shallow : source_color = vec3(0.12, 0.6, 0.68);
uniform vec3 deep : source_color = vec3(0.01, 0.17, 0.27);
uniform float swell = 0.12;
uniform float glow = 1.0;
uniform bool reflections = true;

varying vec3 wpos;

float wave(vec2 p) {
	float a = swell * (0.6 + 0.12 * length(wind));
	return a * (sin(p.x * 0.35 + game_time * 1.1) * 0.5 + sin(p.y * 0.5 - game_time * 1.4 + p.x * 0.2) * 0.35 + sin((p.x - p.y) * 0.9 + game_time * 2.1) * 0.15);
}

void vertex() {
	VERTEX.y += wave(VERTEX.xz);
	wpos = VERTEX;
	float e = 0.4;
	NORMAL = normalize(vec3(wave(wpos.xz - vec2(e, 0)) - wave(wpos.xz + vec2(e, 0)), 2.0 * e, wave(wpos.xz - vec2(0, e)) - wave(wpos.xz + vec2(0, e))));
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 view_pos(vec2 uv, float d, mat4 inv_proj) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, d);
#endif
	vec4 v = inv_proj * vec4(ndc, 1.0);
	return v.xyz / v.w;
}

void fragment() {
	float t = game_time * 0.035;
	vec2 n1 = texture(waves_n, wpos.xz * 0.07 + vec2(t, t * 0.6)).xy * 2.0 - 1.0;
	vec2 n2 = texture(waves_n, wpos.xz * 0.19 - vec2(t * 0.8, -t * 1.3)).xy * 2.0 - 1.0;
	float dist = length(VERTEX);
	vec2 r = (n1 + n2 * 0.7) * mix(0.22, 0.05, smoothstep(10.0, 150.0, dist));
	vec3 base = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 vn = normalize((VIEW_MATRIX * vec4(normalize(base + vec3(r.x, 0.0, -r.y)), 0.0)).xyz);

	float below = VERTEX.z - view_pos(SCREEN_UV, texture(depth_tex, SCREEN_UV).r, INV_PROJECTION_MATRIX).z;
	vec2 uv = SCREEN_UV + r * 0.09 * clamp(below, 0.0, 1.0);
	float through = VERTEX.z - view_pos(uv, texture(depth_tex, uv).r, INV_PROJECTION_MATRIX).z;
	if (through < 0.0) { // ne pas réfracter un objet placé devant l'eau
		uv = SCREEN_UV;
		through = below;
	}
	through = max(through, 0.0);
	vec3 bottom = textureLod(screen_tex, uv, 0.0).rgb;
	vec3 body = mix(shallow, deep, 1.0 - exp(-through * 0.35));
	vec3 absorbed = bottom * exp(-through * vec3(0.9, 0.35, 0.28));
	float opacity = 1.0 - exp(-through * 0.55);

	float fres = 0.03 + 0.97 * pow(1.0 - clamp(dot(vn, VIEW), 0.0, 1.0), 5.0);
	vec4 refl = vec4(0.0);
	if (reflections && dist < 120.0) {
		vec3 dir = reflect(-VIEW, vn);
		vec3 p = VERTEX;
		float stride = 0.35 + dist * 0.02;
		for (int i = 0; i < 22; i++) {
			p += dir * stride;
			stride *= 1.22;
			vec4 c = PROJECTION_MATRIX * vec4(p, 1.0);
			vec2 suv = c.xy / c.w * 0.5 + 0.5;
			if (c.w < 0.0 || suv.x < 0.0 || suv.x > 1.0 || suv.y < 0.0 || suv.y > 1.0) break;
			float gap = view_pos(suv, textureLod(depth_tex, suv, 0.0).r, INV_PROJECTION_MATRIX).z - p.z;
			if (gap > 0.0 && gap < stride * 1.6) {
				vec2 fade = smoothstep(0.0, 0.12, suv) * smoothstep(0.0, 0.12, 1.0 - suv);
				refl = vec4(textureLod(screen_tex, suv, 1.0).rgb, fade.x * fade.y);
				break;
			}
		}
	}

	float foam_n = texture(noise_tex, wpos.xz * 0.35 + vec2(t, -t) * 1.5).r;
	float foam = smoothstep(0.55, 0.0, below - foam_n * 0.55 + sin(game_time * 1.3 + foam_n * 6.0) * 0.06);
	foam *= step(0.0, below);

	ALBEDO = mix(body * opacity, vec3(0.9, 0.96, 1.0), foam);
	EMISSION = body * opacity * 0.22 * glow + absorbed * (1.0 - opacity) * (1.0 - fres) * (1.0 - foam) + refl.rgb * refl.a * fres * (1.0 - foam);
	SPECULAR = 0.5 * (1.0 - refl.a * 0.9);
	ROUGHNESS = mix(0.06, 0.8, foam);
	NORMAL = vn;
}
