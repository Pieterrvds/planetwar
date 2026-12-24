shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Energy field of a Shield Dome.
uniform vec3 tint : source_color = vec3(0.35, 0.78, 1.0);
uniform float power = 1.0;
uniform float hit = 0.0;
// 0 plain, 1 thick honeycomb, 2 flowing waves, 3 rings that spread out.
uniform int pattern = 0;
varying vec3 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	float lat = asin(clamp(normalize(spot).y, -1.0, 1.0));
	float lon = atan(spot.z, spot.x);
	vec2 g = abs(fract(vec2(lon * 3.2, lat * 5.0 + 0.5 * step(0.5, fract(lon * 1.6)))) - 0.5);
	float lines = smoothstep(0.44, 0.5, max(g.x, g.y));
	if (pattern == 1) {
		vec2 c = abs(fract(vec2(lon * 4.8, lat * 7.0 + 0.5 * step(0.5, fract(lon * 2.4)))) - 0.5);
		lines = smoothstep(0.36, 0.5, max(c.x, c.y)) * 1.5;
	} else if (pattern == 2) {
		lines = pow(0.5 + 0.5 * sin(lat * 24.0 + sin(lon * 5.0 + TIME) * 2.0 - TIME * 3.0), 6.0) * 1.3;
	} else if (pattern == 3) {
		lines = pow(0.5 + 0.5 * sin(lat * 20.0 + TIME * 4.0), 14.0) * 1.8 + 0.5 * smoothstep(0.46, 0.5, g.x);
	}
	float wave = 0.5 + 0.5 * sin(spot.y * 14.0 - TIME * 5.0);
	ALBEDO = tint * (0.07 + rim * 0.6 + lines * 0.22 * wave + hit * 0.7) * power;
}
