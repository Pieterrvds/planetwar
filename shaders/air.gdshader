shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_front, shadows_disabled;
// Thin glow around the planet, brighter on the sunny side.
uniform vec3 tint : source_color = vec3(0.35, 0.66, 1.0);
uniform vec3 sun = vec3(0.45, 0.6, 0.65);
varying vec3 outward;

void vertex() {
	outward = normalize((MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz);
}

void fragment() {
	// Only the far side is drawn, so the glow never washes out the ground itself.
	float depth = clamp(abs(dot(NORMAL, VIEW)) / 0.47, 0.0, 1.0);
	float light = 0.3 + 0.9 * clamp(dot(normalize(outward), normalize(sun)) * 0.8 + 0.45, 0.0, 1.0);
	ALBEDO = tint * pow(depth, 2.6) * light * 0.62;
}
