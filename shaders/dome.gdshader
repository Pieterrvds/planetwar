shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Energy field of a Shield Dome.
uniform vec3 tint : source_color = vec3(0.35, 0.78, 1.0);
uniform float power = 1.0;
uniform float hit = 0.0;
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
	float wave = 0.5 + 0.5 * sin(spot.y * 14.0 - TIME * 5.0);
	ALBEDO = tint * (0.07 + rim * 0.6 + lines * 0.22 * wave + hit * 0.7) * power;
}
