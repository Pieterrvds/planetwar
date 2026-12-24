shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
// Rivers and roads: ribbons that lie on the ground. UV.x = across, UV.y = along.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform float water = 1.0;
uniform float glow = 0.0;

void vertex() {
	// A little towards the camera, so the ground never swallows it.
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	VERTEX += normalize(eye - VERTEX) * 0.022;
}

void fragment() {
	float side = abs(UV.x);
	vec3 a = texture(noise, vec2(UV.x * 0.05, UV.y * 0.35 - TIME * 0.03 * water)).rgb;
	vec3 b = texture(noise, vec2(UV.x * 0.13 + 0.4, UV.y * 1.3 - TIME * 0.07 * water)).rgb;
	float ragged = side + (a.g - 0.5) * 0.35 + (b.r - 0.5) * 0.2;
	vec3 river = mix(tint * (0.6 + b.g * 0.5) + vec3(0.01, 0.05, 0.05), tint * tint, 0.25 * (1.0 - glow));
	river = mix(river, vec3(0.8, 0.9, 0.93), smoothstep(0.7, 0.85, b.r) * 0.55 * (1.0 - glow));
	// Two tracks with a paler middle.
	float track = smoothstep(0.3, 0.12, abs(side - 0.46));
	vec3 road = tint * (0.78 + b.g * 0.4) * (1.0 - 0.22 * track);
	ALBEDO = mix(road, river, water) * (1.0 - 0.9 * glow);
	EMISSION = mix(tint * tint * 0.3, tint * 1.1, smoothstep(0.3, 0.75, b.g * (1.1 - 0.5 * side))) * glow;
	ROUGHNESS = mix(0.95, 0.3, water * (1.0 - glow));
	SPECULAR = mix(0.1, 0.5, water);
	ALPHA = smoothstep(1.0, mix(0.55, 0.75, water), ragged) * COLOR.a * mix(0.8, 0.95, water);
}
