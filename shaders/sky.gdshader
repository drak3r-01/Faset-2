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

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

vec4 clouds(vec3 d, vec3 sun) {
	if (d.y < 0.02) return vec4(0.0);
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
			col += LIGHT0_COLOR * smoothstep(size, size + 0.0003, dot(d, sun)) * mix(14.0, 1.6, night);
			if (night > 0.01 && d.y > 0.0) {
				vec3 g = d * 190.0;
				float h = hash(floor(g));
				float star = step(0.9972, h) * smoothstep(0.5, 0.1, length(fract(g) - 0.5));
				col += star * night * (0.6 + 0.4 * sin(t * 2.0 + h * 900.0)) * smoothstep(0.0, 0.25, d.y) * 1.6;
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
