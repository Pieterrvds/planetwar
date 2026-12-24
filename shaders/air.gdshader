shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_front, shadows_disabled;
// Soft glow around the edge of a planet.
uniform vec3 tint : source_color = vec3(0.45, 0.8, 1.0);

void fragment() {
	// Only the far side is drawn, so the glow never washes out the ground itself.
	float facing = abs(dot(NORMAL, VIEW));
	ALBEDO = tint * pow(clamp(facing / 0.52, 0.0, 1.0), 1.6) * 0.75;
}
