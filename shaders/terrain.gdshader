// Sol : neige, herbe, sable ou poussière sur le plat (snow_tex), roche dans les pentes,
// chemins (COLOR.r), pavés (COLOR.g), et un second sol au ras de l'eau (low_tex : la plage).
shader_type spatial;

uniform sampler2D snow_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cobble_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cobble_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D path_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D low_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D low_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float low_top = -1000.0;  // altitude où commence le sol normal
uniform float glitter = 1.0;  // paillettes de neige
uniform float strata = 0.0;  // 1 : canyon rayé de couches de couleur
uniform vec3 far_rock : source_color = vec3(0.2, 0.25, 0.32);
uniform vec3 path_tint : source_color = vec3(0.93, 0.89, 0.9);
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

	// deux échelles tournées l'une par rapport à l'autre, mélangées par taches : pas de motif répété
	vec2 uv = wpos.xz * 0.15;
	vec2 uv2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * wpos.xz * 0.083 + 0.37;
	float blend = smoothstep(0.35, 0.65, mid.g * 0.4 + big.b * 0.6);
	vec3 col = mix(texture(snow_tex, uv).rgb, texture(snow_tex, uv2).rgb, blend) * mix(vec3(0.86, 0.91, 1.0), vec3(1.0), big.r);
	vec2 sn = mix(texture(snow_n, uv).xy, texture(snow_n, uv2).xy, blend) * 2.0 - 1.0;
	sn += (texture(rock_n, wpos.xz * 0.9).xy * 2.0 - 1.0) * 0.25 * (1.0 - smoothstep(6.0, 25.0, dist));

	float beach = 0.0;
	if (low_top > -900.0) {
		beach = 1.0 - smoothstep(-0.35, 0.35, wpos.y - low_top + (mid.g - 0.5) * 1.6 + (big.g - 0.5) * 1.2);
		if (beach > 0.0) {
			vec2 b1 = wpos.xz * 0.13;
			col = mix(col, mix(texture(low_tex, b1).rgb, texture(low_tex, uv2).rgb, blend * 0.5), beach);
			sn = mix(sn, (mix(texture(low_n, b1).xy, texture(low_n, uv2).xy, blend * 0.5) * 2.0 - 1.0) * 1.6, beach);
		}
	}

	float path = COLOR.r * smoothstep(0.15, 0.55, COLOR.r + mid.g - 0.5);
	if (COLOR.r > 0.01) {  // neige tassée et traces de pas
		vec2 p1 = wpos.xz * 0.3;
		vec2 p2 = uv2 * 2.3;
		col = mix(col, mix(texture(path_tex, p1).rgb, texture(path_tex, p2).rgb, blend) * path_tint, path);
		sn = mix(sn, (mix(texture(path_n, p1).xy, texture(path_n, p2).xy, blend) * 2.0 - 1.0) * 2.0, path);
	}

	float paved = smoothstep(0.32, 0.62, COLOR.g * 0.75 + (mid.r - 0.5) * 1.1 + (big.g - 0.5) * 0.3);
	if (COLOR.g > 0.01) {
		vec3 stones = texture(cobble_tex, wpos.xz * 0.26).rgb;
		col = mix(col, stones, paved * 0.92);
		sn = mix(sn, (texture(cobble_n, wpos.xz * 0.26).xy * 2.0 - 1.0) * 4.0, paved);
	}

	// roche en projection à trois axes : pas d'étirement sur les falaises
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	float rs = dist > 120.0 ? 0.03 : 0.16;
	vec3 rock = texture(rock_tex, wpos.zy * rs).rgb * w.x + texture(rock_tex, wpos.xz * rs).rgb * w.y + texture(rock_tex, wpos.xy * rs).rgb * w.z;
	vec2 rn = (texture(rock_n, wpos.zy * rs).xy * w.x + texture(rock_n, wpos.xz * rs).xy * w.y + texture(rock_n, wpos.xy * rs).xy * w.z) * 2.0 - 1.0;
	float far = smoothstep(90.0, 160.0, dist);  // au loin, des parois et non des blocs
	rock = mix(rock, far_rock, far * 0.6);
	rn *= 1.0 - far * 0.5;
	if (strata > 0.0) {  // couches horizontales légèrement ondulées
		float y = wpos.y * 0.55 + (big.b - 0.5) * 2.2 + (mid.r - 0.5) * 0.35;
		float band = texture(noise_tex, vec2(0.31, y * 0.045)).r;
		float fine = texture(noise_tex, vec2(0.77, y * 0.21)).g;
		rock *= mix(vec3(1.0), mix(vec3(0.72, 0.5, 0.42), vec3(1.35, 1.2, 0.98), smoothstep(0.3, 0.7, band)) * (0.82 + 0.36 * fine), strata);
	}
	float cliff = 1.0 - smoothstep(0.62, 0.8, n.y + (mid.r - 0.5) * 0.35);
	// strates de neige accrochées à la falaise
	cliff *= smoothstep(0.25, 0.5, texture(noise_tex, vec2(wpos.x + wpos.z, wpos.y * 5.0) * 0.03).g + 0.12 + strata);
	col = mix(col, rock * rock_tint, cliff);

	float wet = 1.0 - smoothstep(0.0, 0.7, wpos.y - water_level + (mid.r - 0.5) * 0.5);
	col *= mix(1.0, 0.5, wet);

	ALBEDO = col;
	ROUGHNESS = mix(mix(0.82, 0.5, paved), 0.35, wet * 0.8);
	SPECULAR = 0.45;
	// paillettes de neige, seulement de près
	if (dist < 22.0) {
		vec2 cell = floor(wpos.xz * 55.0);
		float h = hash(cell);
		float glint = step(0.988, h) * pow(max(sin(h * 900.0 + dot(VIEW, vec3(31.0, 47.0, 23.0))), 0.0), 24.0);
		EMISSION = vec3(0.9, 0.95, 1.0) * glint * 0.9 * glitter * (1.0 - beach) * (1.0 - cliff) * (1.0 - wet) * (1.0 - paved) * (1.0 - dist / 22.0);
	}
	vec2 p = mix(sn * 0.2 * (1.0 - smoothstep(15.0, 60.0, dist) * 0.7), rn * 1.3, cliff);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + vec3(p.x, 0.0, -p.y)), 0.0)).xyz);
}
