shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Birds that flap their wings, each in its own rhythm.
uniform vec3 tint : source_color;

void vertex() {
	float beat = sin(TIME * 9.0 + float(INSTANCE_ID) * 1.7) * smoothstep(-0.4, 0.5, sin(TIME * 0.8 + float(INSTANCE_ID)));
	VERTEX.y += abs(VERTEX.x) * (0.25 + beat * 0.75);
}

void fragment() {
	ALBEDO = tint;
	EMISSION = tint * 0.25;
	ROUGHNESS = 1.0;
}
