shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Bands of dust and ice around a planet.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 one : source_color;
uniform vec3 two : source_color;
uniform vec3 three : source_color;

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float band = texture(noise, vec2(r * 1.7, 0.31)).g * 0.6 + texture(noise, vec2(r * 5.3, 0.77)).b * 0.55;
	float grain = texture(noise, UV * 9.0).g;
	vec3 color = mix(one, two, smoothstep(0.35, 0.7, band));
	color = mix(color, three, smoothstep(0.62, 0.9, texture(noise, vec2(r * 3.1, 0.1)).r));
	float edge = smoothstep(0.745, 0.765, r) * smoothstep(1.0, 0.97, r);
	float gap = 1.0 - 0.85 * smoothstep(0.012, 0.004, abs(r - 0.885));
	ALBEDO = color * (0.75 + grain * 0.4);
	ALPHA = edge * gap * (0.28 + 0.6 * smoothstep(0.3, 0.8, band));
}
