shader_type spatial;
// Planet surface: vertex colours with fine detail on top.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 air : source_color;
varying vec3 spot;
varying vec3 facing;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	spot = VERTEX;
	facing = abs(NORMAL);
}

vec3 sample3(vec3 p, vec3 w) {
	return texture(noise, p.zy).rgb * w.x + texture(noise, p.xz).rgb * w.y + texture(noise, p.xy).rgb * w.z;
}

void fragment() {
	vec3 w = pow(facing, vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 rough = sample3(spot * 0.21, w);
	vec3 fine = sample3(spot * 1.1 + 0.37, w);
	float shade = 0.72 + rough.g * 0.32 + fine.g * 0.34;
	shade *= 1.0 - 0.2 * smoothstep(0.72, 0.95, rough.b);
	vec3 base = mix(vec3(dot(COLOR.rgb, vec3(0.3, 0.6, 0.1))), COLOR.rgb, 0.8);
	ALBEDO = base * shade;
	// Small bumps: the noise pushes the normal around a little.
	vec3 push = (rough - 0.5) * 0.55 + (fine - 0.5) * 0.6;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(push, 0.0)).xyz);
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	// Haze towards the horizon.
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 3.5);
	EMISSION = air * rim * 0.16;
}
