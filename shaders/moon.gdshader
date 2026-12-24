shader_type spatial;
// A small moon with plains and craters.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
varying vec3 spot;

void vertex() {
	spot = normalize(VERTEX);
}

void fragment() {
	vec3 w = pow(abs(spot), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 p = spot * 0.32;
	vec3 a = texture(noise, p.zy).rgb * w.x + texture(noise, p.xz).rgb * w.y + texture(noise, p.xy).rgb * w.z;
	vec3 color = tint * (0.62 + a.g * 0.6);
	vec3 bump = (a - 0.5) * 0.5;
	// The nearest crater in a grid of cells.
	vec3 q = spot * 2.4;
	vec3 cell = floor(q);
	float best = 9.0;
	vec3 way = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		vec3 c = cell + vec3(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1)) - step(fract(q), vec3(0.5));
		vec3 r = fract(sin(vec3(dot(c, vec3(12.7, 31.1, 74.7)), dot(c, vec3(26.9, 18.3, 24.6)), dot(c, vec3(11.5, 27.1, 12.4)))) * 4375.5);
		vec3 to = normalize(c + r) - spot;
		float d = length(to) / (0.08 + 0.16 * r.x);
		if (d < best) {
			best = d;
			way = normalize(to + 0.0001);
		}
	}
	color *= mix(0.68, 1.0, smoothstep(0.6, 0.95, best)) * (1.0 + 0.28 * smoothstep(0.2, 0.0, abs(best - 1.05)));
	bump += way * 0.7 * smoothstep(1.0, 0.8, best) * smoothstep(0.3, 0.8, best);
	ALBEDO = color;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(bump, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
}
