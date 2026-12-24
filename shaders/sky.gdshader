// Ciel : dégradé selon la hauteur du soleil, soleil ou lune, nuages, étoiles, aurore.
shader_type sky;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
render_mode use_half_res_pass;
#endif

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 top_color : source_color;
uniform vec3 horizon_color : source_color;
uniform vec3 glow_color : source_color;
uniform vec3 cloud_lit : source_color;
uniform vec3 cloud_dark : source_color;
uniform float cover = 0.4;
uniform float night = 0.0;
uniform float aurora = 0.0;
uniform float t = 0.0;
uniform float space = 0.0;  // 1 : ciel noir, Terre à l'horizon, pas de nuages

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

vec4 clouds(vec3 d, vec3 sun) {
	if (d.y < 0.02 || space > 0.5) return vec4(0.0);
	vec2 p = d.xz / (d.y + 0.12);
	vec2 drift = vec2(t * 0.004, t * 0.0015);
	float n = texture(noise_tex, p * 0.07 + drift).b * 0.65 + texture(noise_tex, p * 0.19 + drift * 1.7).r * 0.35;
	float a = smoothstep(1.0 - cover, 1.0 - cover + 0.32, n);
	float lit = clamp(n - texture(noise_tex, (p + sun.xz * 0.5) * 0.07 + drift).b * 0.65 + 0.35, 0.0, 1.0);
	vec3 c = mix(cloud_dark, cloud_lit, lit) + glow_color * pow(max(dot(d, sun), 0.0), 8.0) * 0.5;
	return vec4(c, a * smoothstep(0.02, 0.2, d.y));
}

vec3 curtains(vec3 d) {
	vec3 sum = vec3(0.0);
	if (d.y < 0.05) return sum;
	for (int i = 0; i < 14; i++) {
		float h = 0.7 + float(i) * 0.045;
		vec2 p = d.xz / d.y * h;
		float n = texture(noise_tex, p * 0.045 + vec2(t * 0.0022, t * 0.0011)).b;
		float m = texture(noise_tex, p * 0.16 + vec2(-t * 0.004, 0.0)).r;
		float band = smoothstep(0.09, 0.0, abs(n - 0.5)) * (0.45 + m * 0.8);
		float k = float(i) / 13.0;
		sum += mix(vec3(0.08, 1.0, 0.45), vec3(0.55, 0.15, 0.95), k) * band * exp(-k * 2.2);
	}
	return sum * 0.17 * smoothstep(0.05, 0.3, d.y);
}

// La Terre vue de la Lune : océans, continents, nuages, terminateur et halo.
vec4 earth(vec3 d, vec3 sun) {
	vec3 at = normalize(vec3(-0.55, 0.42, -0.75));
	float radius = 0.15;
	vec3 right = normalize(cross(at, vec3(0.0, 1.0, 0.0)));
	vec2 p = vec2(dot(d, right), dot(d, cross(right, at))) / radius;
	if (dot(d, at) < 0.0) return vec4(0.0);
	float r = length(p);
	vec3 halo = vec3(0.25, 0.55, 1.0) * exp(-max(r - 1.0, 0.0) * 9.0) * 0.55;
	if (r > 1.0) return vec4(halo, 0.0);
	vec3 n = vec3(p, sqrt(1.0 - r * r));
	vec2 uv = vec2(atan(n.x, n.z) * 0.16 + t * 0.0006, n.y * 0.3);
	float land = smoothstep(0.5, 0.56, texture(noise_tex, uv * 0.9 + 0.2).b + (texture(noise_tex, uv * 3.0).r - 0.5) * 0.25);
	float veil = smoothstep(0.45, 0.75, texture(noise_tex, uv * vec2(1.4, 3.2) + 0.6).r * 0.6 + texture(noise_tex, uv * 0.8 + 0.7).b * 0.4);
	vec3 c = mix(vec3(0.02, 0.13, 0.42), mix(vec3(0.1, 0.3, 0.09), vec3(0.5, 0.4, 0.2), texture(noise_tex, uv * 2.0).g), land);
	c = mix(c, vec3(0.95), max(veil * 0.85, smoothstep(0.86, 0.93, abs(n.y))));
	float lit = clamp(dot(n, normalize(vec3(0.65, 0.35, 0.6))) * 1.3 + 0.12, 0.02, 1.0);
	return vec4(c * lit * 1.25 + vec3(0.2, 0.5, 1.0) * pow(1.0 - n.z, 3.0) * lit, 1.0);
}

void sky() {
	vec3 d = EYEDIR;
	vec3 sun = LIGHT0_DIRECTION;
	float up = max(d.y, 0.0);
	vec3 col = mix(horizon_color, top_color, pow(up, 0.55));
	float s = max(dot(d, sun), 0.0);
	col += glow_color * (pow(s, 6.0) * 0.35 * (1.0 - up) + pow(s, 64.0) * 0.5);
	if (!AT_CUBEMAP_PASS) {
		if (AT_HALF_RES_PASS) {
			vec4 c = clouds(d, sun);
			vec3 au = aurora > 0.01 ? curtains(d) * aurora * (1.0 - c.a) : vec3(0.0);
			COLOR = c.rgb * c.a + au;
			ALPHA = c.a;
		} else {
			// disque du soleil (ou de la lune, plus grand et plus doux)
			float size = mix(0.9994, 0.9988, night);
			col += LIGHT0_COLOR * smoothstep(size, size + 0.0003, dot(d, sun)) * mix(7.0, 1.6, night);
			if (night > 0.01 && d.y > 0.0) {
				vec3 g = d * 190.0;
				float h = hash(floor(g));
				float star = step(0.9972, h) * smoothstep(0.5, 0.1, length(fract(g) - 0.5));
				if (space > 0.5) col += vec3(0.16, 0.13, 0.24) * pow(texture(noise_tex, d.xz * 0.35 + d.y * 0.3).b, 3.0) * smoothstep(0.5, 0.0, abs(dot(d, normalize(vec3(0.5, 0.45, -0.3)))));
				col += star * night * (0.6 + 0.4 * sin(t * 2.0 + h * 900.0)) * smoothstep(0.0, 0.25, d.y) * 1.6;
			}
			if (space > 0.5) {
				vec4 e = earth(d, sun);
				col = mix(col, vec3(0.0), e.a) + e.rgb;
			}
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
			vec4 c = clouds(d, sun);
			COLOR = mix(col, c.rgb, c.a) + (aurora > 0.01 ? curtains(d) * aurora * (1.0 - c.a) : vec3(0.0));
#else
			COLOR = col * (1.0 - HALF_RES_COLOR.a) + HALF_RES_COLOR.rgb;
#endif
		}
	} else {
		vec4 c = clouds(d, sun);
		COLOR = mix(col, c.rgb, c.a) + vec3(0.03, 0.22, 0.12) * aurora * up;
	}
}
