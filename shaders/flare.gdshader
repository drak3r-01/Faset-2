// Reflets d'objectif : halo, étoile, traînée et fantômes alignés avec le soleil.
shader_type canvas_item;
render_mode blend_add, unshaded;

uniform vec2 sun = vec2(0.5);
uniform vec3 tint : source_color = vec3(1.0, 0.9, 0.7);
uniform float power = 1.0;
uniform float aspect = 1.77;

float ghost(vec2 p, vec2 at, float r, float soft) {
	return smoothstep(r, r * soft, length(p - at));
}

float hexagon(vec2 p, vec2 at, float r) {
	vec2 q = abs(p - at);
	return smoothstep(r, r * 0.9, max(q.x * 0.866 + q.y * 0.5, q.y));
}

void fragment() {
	vec2 k = vec2(aspect, 1.0);
	vec2 p = (UV - 0.5) * k;
	vec2 s = (sun - 0.5) * k;
	vec2 d = p - s;
	float r = length(d);
	float a = atan(d.y, d.x);
	vec3 c = tint * (0.028 / (r + 0.035) - 0.02);
	c += tint * pow(abs(cos(a * 4.0 + 0.3)), 60.0) * 0.16 * exp(-r * 5.0);
	c += tint * pow(abs(cos(a * 9.0 + 1.1)), 90.0) * 0.08 * exp(-r * 4.0);
	c += vec3(0.35, 0.6, 1.0) * exp(-abs(d.y) * 130.0) * exp(-abs(d.x) * 2.4) * 0.35;
	// anneau irisé
	c += (0.5 + 0.5 * cos(6.283 * ((r - 0.34) * 9.0 + vec3(0.0, 0.33, 0.67)))) * smoothstep(0.05, 0.0, abs(r - 0.37)) * 0.05;
	// fantômes, de l'autre côté du centre
	c += vec3(1.0, 0.55, 0.2) * hexagon(p, -s * 0.35, 0.05) * 0.07;
	c += vec3(0.3, 1.0, 0.6) * hexagon(p, -s * 0.62, 0.028) * 0.1;
	c += vec3(0.35, 0.55, 1.0) * hexagon(p, -s * 0.95, 0.09) * 0.05;
	c += vec3(1.0, 0.4, 0.75) * ghost(p, s * 0.45, 0.04, 0.2) * 0.07;
	c += vec3(0.5, 0.8, 1.0) * ghost(p, -s * 1.4, 0.16, 0.85) * 0.035;
	COLOR = vec4(max(c, 0.0) * power, 1.0);
}
