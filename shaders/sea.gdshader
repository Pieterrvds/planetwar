shader_type spatial;
// Water with a sun glint, or glowing lava.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform float lava = 0.0;
varying vec3 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	vec3 w = pow(abs(normalize(spot)), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 p = spot * 0.42;
	vec2 flow = vec2(TIME * 0.006, TIME * 0.004);
	vec3 a = texture(noise, p.zy + flow).rgb * w.x + texture(noise, p.xz + flow).rgb * w.y + texture(noise, p.xy + flow).rgb * w.z;
	vec3 b = texture(noise, p.yz * 1.7 - flow).rgb * w.x + texture(noise, p.zx * 1.7 - flow).rgb * w.y + texture(noise, p.yx * 1.7 - flow).rgb * w.z;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 water = tint * (0.75 + a.g * b.g * 1.1) + vec3(0.1, 0.2, 0.28) * rim;
	float crust = smoothstep(0.35, 0.75, a.r * 0.6 + b.g * 0.5);
	ALBEDO = mix(water, vec3(0.03, 0.012, 0.01), lava);
	EMISSION = lava * tint * mix(1.25, 0.06, crust);
	NORMAL = normalize(NORMAL + (vec3(a.g, b.g, a.b) - 0.5) * 0.12 * (1.0 - lava));
	ROUGHNESS = mix(0.22, 0.95, lava);
	SPECULAR = mix(0.6, 0.1, lava);
}
