shader_type sky;
// Deep space: stars, a faint band of dust and the tear between the realities.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float tension = 0.0;
// Always in the same place, so you know where you are looking.
uniform vec3 sun = vec3(0.035, 0.3, -0.95);

float hash(vec3 p) {
	p = fract(p * 0.3183 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float stars(vec3 dir, float scale, float rare) {
	vec3 p = dir * scale;
	vec3 cell = floor(p);
	float h = hash(cell);
	if (h < rare) {
		return 0.0;
	}
	vec3 spot = vec3(hash(cell + 3.1), hash(cell + 7.7), hash(cell + 11.3)) * 0.6 + 0.2;
	float d = length(fract(p) - spot);
	return smoothstep(0.13, 0.0, d) * (h - rare) / (1.0 - rare);
}

void sky() {
	vec3 dir = EYEDIR;
	vec2 uv = dir.xy / (1.0 + abs(dir.z));
	// Dust band.
	float band = dot(dir, normalize(vec3(0.55, 0.6, 0.32)));
	float dust = texture(noise, uv * 0.55).r * 0.6 + texture(noise, uv * 1.7 + 0.4).r * 0.4;
	float milky = exp(-band * band * 9.0) * smoothstep(0.25, 0.95, dust);
	vec3 color = vec3(0.012, 0.016, 0.045);
	color += milky * vec3(0.13, 0.17, 0.36);
	color += exp(-band * band * 26.0) * pow(dust, 3.0) * vec3(0.4, 0.2, 0.26);
	color += pow(texture(noise, uv * 0.3 + 0.2).g, 3.0) * vec3(0.13, 0.05, 0.24);
	float s = 1.7 * stars(dir, 46.0, 0.86) * 0.9 + stars(dir, 90.0, 0.8) * 0.6 * (0.5 + milky) + stars(dir, 19.0, 0.95) * 1.2;
	color += s * mix(vec3(0.75, 0.85, 1.0), vec3(1.0, 0.86, 0.7), hash(floor(dir * 46.0) + 5.0));
	// The tear grows as the planets close in.
	vec2 p = dir.xy / max(0.2, abs(dir.z));
	float bend = (texture(noise, vec2(p.y * 0.16, 0.3)).r - 0.5) * 0.7 + (texture(noise, vec2(p.y * 0.7, 0.7)).g - 0.5) * 0.1;
	float d = abs(p.x + 0.35 * p.y - 0.12 - bend);
	float width = mix(0.0025, 0.03, tension);
	float along = smoothstep(-1.1, -0.1, p.y) * (1.0 - smoothstep(0.55, 1.2, p.y)) * step(dir.z, 0.0);
	float core = smoothstep(width, 0.0, d) * along;
	float halo = exp(-d * mix(16.0, 4.0, tension)) * along;
	color += vec3(0.42, 0.5, 1.0) * halo * mix(0.09, 0.4, tension) * (0.6 + dust * 0.6);
	color += vec3(0.85, 0.9, 1.0) * core * mix(0.45, 1.2, tension);
	// The sun: a warm disc with soft spots and a gentle glow, never blinding.
	vec3 to_sun = normalize(sun);
	float off = acos(clamp(dot(dir, to_sun), -1.0, 1.0)) / 0.043;
	if (off < 14.0) {
		vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to_sun));
		vec2 at = vec2(dot(dir, side), dot(dir, cross(to_sun, side))) / 0.043;
		float angle = atan(at.y, at.x);
		float rays = texture(noise, vec2(angle / TAU * 2.0, 0.15)).r * 0.6 + texture(noise, vec2(angle / TAU * 5.0, 0.6)).g * 0.4;
		float glow = exp(-max(off - 1.0, 0.0) * mix(1.5, 0.85, rays)) * 0.5 + exp(-off * 0.36) * 0.2;
		float disc = 1.0 - smoothstep(0.94, 1.03, off);
		float bulge = sqrt(max(0.0, 1.0 - off * off));
		vec2 round_at = at * (1.0 + 0.45 * off * off);
		float grain = texture(noise, round_at * 0.17 + 0.3).r * 0.6 + texture(noise, round_at * 0.5).g * 0.4;
		vec3 face = mix(vec3(1.0, 0.36, 0.06), vec3(1.0, 0.78, 0.3), clamp(0.2 + 0.75 * bulge + (grain - 0.5) * 0.9, 0.0, 1.0));
		color = mix(color, color * 0.4, disc) + vec3(1.0, 0.55, 0.2) * glow * (1.0 - disc);
		color = mix(color, face * 1.25, disc);
	}
	COLOR = color;
}
