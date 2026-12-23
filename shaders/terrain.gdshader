// Sol : neige sur le plat, roche dans les pentes, neige tassée sur les chemins (COLOR.r).
shader_type spatial;

uniform sampler2D snow_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 path_color : source_color = vec3(0.66, 0.62, 0.62);
uniform vec3 rock_tint : source_color = vec3(1.0);
uniform float water_level = -1000.0;

varying vec3 wpos;
varying vec3 wnorm;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	wpos = VERTEX;
	wnorm = NORMAL;
}

void fragment() {
	vec3 n = normalize(wnorm);
	float dist = length(VERTEX);
	vec4 big = texture(noise_tex, wpos.xz * 0.013);
	vec4 mid = texture(noise_tex, wpos.xz * 0.09);

	vec2 uv = wpos.xz * 0.22;
	vec3 col = texture(snow_tex, uv).rgb * mix(vec3(0.84, 0.9, 1.0), vec3(1.0), big.r);
	vec2 sn = texture(snow_n, uv).xy * 2.0 - 1.0 + (texture(snow_n, uv * 0.23).xy * 2.0 - 1.0) * 1.3;

	float path = COLOR.r * smoothstep(0.15, 0.55, COLOR.r + mid.g - 0.5);
	col = mix(col, path_color * (0.75 + mid.r * 0.5), path * 0.75);

	// roche en projection à trois axes : pas d'étirement sur les falaises
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	float rs = dist > 120.0 ? 0.04 : 0.16;
	vec3 rock = texture(rock_tex, wpos.zy * rs).rgb * w.x + texture(rock_tex, wpos.xz * rs).rgb * w.y + texture(rock_tex, wpos.xy * rs).rgb * w.z;
	vec2 rn = (texture(rock_n, wpos.zy * rs).xy * w.x + texture(rock_n, wpos.xz * rs).xy * w.y + texture(rock_n, wpos.xy * rs).xy * w.z) * 2.0 - 1.0;
	float cliff = 1.0 - smoothstep(0.62, 0.8, n.y + (mid.r - 0.5) * 0.35);
	// strates de neige accrochées à la falaise
	cliff *= smoothstep(0.25, 0.5, texture(noise_tex, vec2(wpos.x + wpos.z, wpos.y * 5.0) * 0.03).g + 0.12);
	col = mix(col, rock * rock_tint, cliff);

	float wet = 1.0 - smoothstep(0.0, 0.7, wpos.y - water_level + (mid.r - 0.5) * 0.5);
	col *= mix(1.0, 0.5, wet);

	ALBEDO = col;
	ROUGHNESS = mix(0.82, 0.35, wet * 0.8);
	SPECULAR = 0.45;
	// paillettes de neige, seulement de près
	if (dist < 22.0) {
		vec2 cell = floor(wpos.xz * 55.0);
		float h = hash(cell);
		float glint = step(0.988, h) * pow(max(sin(h * 900.0 + dot(VIEW, vec3(31.0, 47.0, 23.0))), 0.0), 24.0);
		EMISSION = vec3(0.9, 0.95, 1.0) * glint * 0.9 * (1.0 - cliff) * (1.0 - wet) * (1.0 - dist / 22.0);
	}
	vec2 p = mix(sn * 0.2 * (1.0 - smoothstep(15.0, 60.0, dist) * 0.7), rn * 1.3, cliff);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + vec3(p.x, 0.0, -p.y)), 0.0)).xyz);
}
