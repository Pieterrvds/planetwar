shader_type spatial;
// Planet surface: vertex colours with fine detail on top.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 air : source_color;
uniform vec3 vein : source_color = vec3(0.0);
uniform float veins = 0.0;   // glowing cracks
uniform float plates = 0.0;  // steel panels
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
	if (plates > 0.0) {
		// Panels with seams between them, some a little darker.
		vec3 q = spot * 2.1;
		vec3 seam = smoothstep(0.035, 0.012, abs(fract(q) - 0.5));
		vec3 cell = floor(q + 0.5);
		float tone = fract(sin(dot(cell, vec3(12.9, 78.2, 37.7))) * 437.5);
		shade *= mix(1.0, (0.82 + tone * 0.34) * (1.0 - 0.45 * max(seam.x, max(seam.y, seam.z))), plates);
	}
	ALBEDO = base * shade;
	// Small bumps: the noise pushes the normal around a little.
	vec3 push = (rough - 0.5) * 0.55 + (fine - 0.5) * 0.6;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(push, 0.0)).xyz);
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	// Haze towards the horizon.
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 3.5);
	EMISSION = air * rim * 0.16;
	if (veins > 0.0) {
		vec3 lines = sample3(spot * 0.17 + 0.6, w);
		float crack = smoothstep(0.03, 0.004, abs(lines.g - 0.5)) * smoothstep(0.4, 0.62, rough.r + 0.1);
		EMISSION += vein * crack * veins * (0.8 + 0.25 * sin(TIME * 1.3 + spot.x * 3.0));
	}
}
