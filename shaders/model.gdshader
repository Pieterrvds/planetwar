shader_type spatial;
// Buildings, people and trees. UV.x = glow, UV.y = metal.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float burnt = 0.0;
varying vec3 spot;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	spot = VERTEX;
}

void fragment() {
	float dirt = texture(noise, spot.xy * 1.3 + spot.z).g * 0.6 + texture(noise, spot.zy * 3.1).g * 0.4;
	vec3 color = COLOR.rgb * mix(0.78, 1.12, dirt);
	color = mix(vec3(dot(color, vec3(0.3, 0.6, 0.1))), color, 0.84);
	color = mix(color, vec3(0.012) + color * 0.13, burnt);
	ALBEDO = color * (1.0 - UV.x * 0.7);
	EMISSION = COLOR.rgb * UV.x * 1.5 * (1.0 - burnt);
	METALLIC = 0.0;
	SPECULAR = mix(0.25, 0.75, UV.y);
	ROUGHNESS = mix(0.92, 0.36, UV.y) + burnt * 0.3;
}
