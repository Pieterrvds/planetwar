shader_type spatial;
// Water with waves, bright shallows and surf along the coast, or glowing lava.
// COLOR.r = how deep it is: 0 on the beach, 1 far from land.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform vec3 shore : source_color = vec3(0.8, 0.75, 0.6);
uniform float lava = 0.0;
varying vec3 spot;
varying float depth;

void vertex() {
	spot = VERTEX;
	depth = COLOR.r;
}

vec3 sample3(vec3 p, vec2 flow, vec3 w) {
	return texture(noise, p.zy + flow).rgb * w.x + texture(noise, p.xz + flow).rgb * w.y + texture(noise, p.xy + flow).rgb * w.z;
}

void fragment() {
	vec3 w = pow(abs(normalize(spot)), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec2 flow = vec2(TIME * 0.006, TIME * 0.004);
	vec3 a = sample3(spot * 0.42, flow, w);
	vec3 b = sample3(spot * 0.71 + 0.2, -flow, w);
	vec3 c = sample3(spot * 2.6, flow * 2.5, w);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float deep = clamp(depth + (a.r - 0.5) * 0.1, 0.0, 1.0);
	vec3 shallow = mix(tint * 1.3 + vec3(0.02, 0.13, 0.11), shore, 0.22);
	vec3 water = mix(shallow, tint, smoothstep(0.02, 0.5, deep));
	water = mix(water, tint * 0.62, smoothstep(0.45, 1.0, deep));
	water *= 0.74 + a.g * b.g * 0.75 + (c.g - 0.5) * 0.28;
	water += vec3(0.1, 0.2, 0.28) * rim;
	// Surf: a foam edge on the beach and lines of waves that roll in.
	float edge = smoothstep(0.055, 0.015, depth + (c.r - 0.5) * 0.06);
	float roll = smoothstep(0.82, 1.0, sin(depth * 62.0 + TIME * 0.9 + a.r * 9.0)) * smoothstep(0.34, 0.08, depth) * smoothstep(0.42, 0.62, c.r);
	float caps = smoothstep(0.8, 0.92, c.g * 0.6 + b.r * 0.45) * smoothstep(0.3, 0.7, deep) * 0.35;
	float foam = clamp(edge * 0.8 + roll * 0.5 + caps, 0.0, 1.0) * (1.0 - lava);
	water = mix(water, vec3(0.84, 0.93, 0.95), foam);
	// Lava: dark plates that float on the glow, thicker near the coast.
	float crust = smoothstep(0.35, 0.72, a.r * 0.6 + b.g * 0.5 + (1.0 - smoothstep(0.0, 0.3, depth)) * 0.22);
	float seam = smoothstep(0.06, 0.0, abs(b.r - 0.5)) * crust;
	ALBEDO = mix(water, vec3(0.03, 0.012, 0.01), lava);
	// Hot spots are brighter, the rest cools down to a deep glow.
	float heat = smoothstep(0.62, 0.25, a.r * 0.6 + b.g * 0.5) * (0.6 + 0.8 * c.g);
	vec3 melt = mix(tint * tint * 0.55, tint * 1.15 + vec3(0.12, 0.08, 0.02), clamp(heat, 0.0, 1.0));
	EMISSION = lava * (melt * mix(1.0, 0.05, crust) * (0.7 + 0.6 * c.r) + tint * seam * 0.6);
	NORMAL = normalize(NORMAL + (vec3(a.g, b.g, a.b) - 0.5) * 0.12 * (1.0 - lava) + (c - 0.5) * 0.16);
	ROUGHNESS = mix(mix(0.2, 0.8, foam), 0.95, lava);
	SPECULAR = mix(0.6 * (1.0 - foam), 0.1, lava);
}
