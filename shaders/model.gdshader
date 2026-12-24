// Modèles 3D de models/ : texture dépliée en UV, neige déposée là où le ciel est visible.
// COLOR.rgb = teinte et ombre de contact, COLOR.a = exposition à la neige (0 = abrité).
shader_type spatial;

global uniform float snow_cover;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D normal_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_normal;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);  // teinte du climat (Biome, « tones »)
uniform float rough = 0.85;
uniform float metal = 0.0;
uniform float snow = 1.0;
uniform float bump = 0.7;
uniform float ice = 0.0;
uniform float lighten = 0.0;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 col = texture(albedo_tex, UV).rgb * tint;
	col = mix(col, vec3(0.5, 0.78, 0.95), lighten) * COLOR.rgb;
	float patchy = texture(noise_tex, wpos.xz * 0.21 + wpos.y * 0.13).r - 0.5;
	float s = smoothstep(0.62, 0.8, normalize(wnorm).y + patchy * 0.5) * smoothstep(0.35, 0.8, COLOR.a) * snow * snow_cover;
	ALBEDO = mix(col, vec3(0.88, 0.93, 1.0), s);
	ROUGHNESS = mix(rough, 0.8, s);
	METALLIC = metal * (1.0 - s);
	SPECULAR = mix(0.4, 0.5, ice);
	NORMAL_MAP = texture(normal_tex, UV).xyz;
	NORMAL_MAP_DEPTH = bump * (1.0 - s * 0.7);
	EMISSION = vec3(0.02, 0.09, 0.15) * ice * (1.0 - s) * (0.4 + pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0));
}
