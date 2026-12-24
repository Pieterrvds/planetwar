shader_type sky;
// Night sky with a crack between two realities.

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void sky() {
	vec2 p = EYEDIR.xy / max(0.25, abs(EYEDIR.z));
	vec3 low = vec3(0.045, 0.02, 0.13);
	vec3 high = vec3(0.13, 0.05, 0.27);
	vec3 color = mix(low, high, smoothstep(-0.5, 0.9, p.y));

	// Jagged crack, running diagonally behind the planets.
	float zig = abs(fract(p.y * 3.1) - 0.5) * 0.16 + abs(fract(p.y * 7.7 + 0.3) - 0.5) * 0.06;
	float d = abs(p.x + 0.42 * p.y - 0.02 + zig - 0.08);
	float fade = smoothstep(-0.75, 0.1, p.y) * (1.0 - smoothstep(0.35, 0.85, p.y));
	color += vec3(0.75, 0.2, 0.75) * exp(-d * 9.0) * 0.32 * fade;
	color += vec3(1.0, 0.75, 1.0) * smoothstep(0.012, 0.0, d) * fade * 0.8;

	// Stars.
	vec2 grid = p * 26.0;
	vec2 cell = floor(grid);
	float h = hash(cell);
	if (h > 0.72) {
		vec2 spot = vec2(hash(cell + 3.1), hash(cell + 7.7)) * 0.6 + 0.2;
		float size = 0.03 + 0.07 * hash(cell + 1.7);
		color += vec3(1.0, 0.95, 0.85) * smoothstep(size, size * 0.4, length(fract(grid) - spot)) * (h - 0.6) * 2.4;
	}
	COLOR = color;
}
