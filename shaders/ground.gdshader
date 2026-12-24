shader_type spatial;
// Planet surface: vertex colours, with rock on the slopes, a wet shore and fine detail on top.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 air : source_color;
uniform vec3 rock : source_color = vec3(0.5);
uniform vec3 vein : source_color = vec3(0.0);
uniform float veins = 0.0;   // glowing cracks
uniform float plates = 0.0;  // steel panels
uniform float dunes = 0.0;   // ripples in the sand
uniform float ice = 0.0;     // blue cracks in the ice
uniform float glitter = 0.0; // crystals that catch the light
uniform float lava = 0.0;    // the sea is not water
uniform float strata = 1.0;  // layers in the rock
varying vec3 spot;
varying vec3 facing;

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	spot = VERTEX;
	facing = NORMAL;
}

vec3 sample3(vec3 p, vec3 w) {
	return texture(noise, p.zy).rgb * w.x + texture(noise, p.xz).rgb * w.y + texture(noise, p.xy).rgb * w.z;
}

void fragment() {
	vec3 w = pow(abs(facing), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 rough = sample3(spot * 0.21, w);
	vec3 fine = sample3(spot * 1.1 + 0.37, w);
	vec3 grain = sample3(spot * 5.3 + 0.11, w);
	float high = length(spot) - 3.0;
	vec3 up = normalize(spot);
	float steep = 1.0 - dot(up, normalize(facing));

	vec3 base = mix(vec3(dot(COLOR.rgb, vec3(0.3, 0.6, 0.1))), COLOR.rgb, 0.8);
	float light = dot(base, vec3(0.3, 0.6, 0.1));
	float green = smoothstep(0.02, 0.1, base.g - max(base.r, base.b));
	// Dry and lush patches, so no field has a single colour.
	base *= mix(vec3(1.0), mix(vec3(0.74, 0.86, 0.78), vec3(1.32, 1.14, 0.72), smoothstep(0.3, 0.7, rough.r * 0.6 + fine.g * 0.4)), 0.16 + 0.69 * green);

	// Bare rock where it is steep, in layers that follow the height.
	float bare = smoothstep(0.045, 0.14, steep + (fine.r - 0.5) * 0.05) * smoothstep(0.03, 0.1, high);
	float layer = sin((high + (rough.g - 0.5) * 0.035) * 105.0) * 0.5 + 0.5;
	vec3 stone = rock * (0.62 + 0.5 * fine.g) * mix(1.0, mix(0.97, 0.8 + 0.32 * layer, smoothstep(0.08, 0.2, steep)), strata);
	base = mix(base, stone, bare * 0.85 * (1.0 - plates * 0.7));

	float shade = 0.74 + rough.g * 0.26 + fine.g * 0.24 + (grain.g - 0.5) * 0.42;
	shade *= 1.0 - 0.2 * smoothstep(0.72, 0.95, rough.b);
	// Snow and ice are smoother than soil.
	float pale = smoothstep(0.3, 0.6, light);
	shade = mix(shade, 0.97, 0.55 * pale);
	vec3 push = (rough - 0.5) * 0.5 + (fine - 0.5) * 0.62 + (grain - 0.5) * 0.5 * (1.0 - 0.6 * pale);
	if (dunes > 0.0) {
		// Wind ripples: large waves of sand with small ones on top.
		float sand = dunes * (1.0 - bare) * smoothstep(0.012, 0.04, high);
		float flow = spot.x * 0.6 + spot.y * 1.0 + spot.z * 0.35 + (rough.r - 0.5) * 0.45;
		float wave = sin(flow * 26.0);
		shade *= 1.0 + sand * (wave * 0.13 + sin(flow * 92.0 + fine.r * 7.0) * 0.07);
		push += vec3(0.6, 1.0, 0.35) * cos(flow * 26.0) * 0.3 * sand;
	}
	if (plates > 0.0) {
		// Panels with seams between them, some a little darker.
		vec3 q = spot * 2.1;
		vec3 seam = smoothstep(0.035, 0.012, abs(fract(q) - 0.5));
		vec3 cell = floor(q + 0.5);
		float tone = fract(sin(dot(cell, vec3(12.9, 78.2, 37.7))) * 437.5);
		vec3 rivet = smoothstep(0.05, 0.03, abs(fract(q * 6.0) - 0.5)) * smoothstep(0.075, 0.06, abs(fract(q) - 0.5));
		shade *= mix(1.0, (0.8 + tone * 0.4) * (1.0 - 0.5 * max(seam.x, max(seam.y, seam.z))), plates);
		shade *= 1.0 + plates * 0.25 * max(rivet.x, max(rivet.y, rivet.z));
	}
	if (ice > 0.0) {
		float crack = smoothstep(0.022, 0.0, abs(rough.g - 0.5)) + 0.6 * smoothstep(0.03, 0.0, abs(fine.r - 0.5)) * smoothstep(0.45, 0.6, rough.r);
		base = mix(base, vec3(0.06, 0.32, 0.5), clamp(crack, 0.0, 1.0) * ice * 0.55 * (1.0 - bare));
	}
	// Wet sand and the last thin wave that runs up the beach.
	float wet = smoothstep(0.03, 0.01, high) * (1.0 - lava);
	base *= 1.0 - 0.38 * wet;
	float reach = 0.008 + 0.0055 * sin(TIME * 0.9 + rough.r * 14.0) + (fine.g - 0.5) * 0.012;
	float foam = smoothstep(0.0045, 0.0, abs(high - reach)) * (1.0 - lava);
	// Lava leaves a black, burnt edge.
	base *= 1.0 - 0.75 * lava * smoothstep(0.03, 0.006, high);

	// Bright ground such as snow keeps its shape instead of turning plain white.
	base *= 1.0 - 0.3 * smoothstep(0.35, 0.95, light);
	ALBEDO = mix(base * shade, vec3(0.86, 0.93, 0.95), foam * 0.8);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(push, 0.0)).xyz);
	float snow = smoothstep(0.42, 0.7, light) * (1.0 - bare);
	ROUGHNESS = mix(0.95, 0.35, max(wet * 0.8, max(ice * 0.45, plates * 0.4)));
	SPECULAR = mix(0.12, 0.5, max(wet, max(ice * 0.6, plates * 0.6)));
	// Haze towards the horizon.
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 3.5);
	EMISSION = air * rim * 0.16;
	// Snow and crystals sparkle while you turn the planet.
	float spark = smoothstep(0.86, 0.97, grain.b * 0.55 + fract(dot(VIEW, vec3(7.0, 11.0, 5.0)) + fine.b * 9.0) * 0.5);
	EMISSION += spark * (snow * 0.35 + glitter * (0.5 + bare)) * mix(vec3(1.0), vein + 0.25, glitter);
	if (veins > 0.0) {
		vec3 lines = sample3(spot * 0.17 + 0.6, w);
		float crack = smoothstep(0.03, 0.004, abs(lines.g - 0.5)) * smoothstep(0.4, 0.62, rough.r + 0.1);
		EMISSION += vein * crack * veins * (0.8 + 0.25 * sin(TIME * 1.3 + spot.x * 3.0));
	}
}
