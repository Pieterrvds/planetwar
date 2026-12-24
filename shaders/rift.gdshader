shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// A tear in reality. Through it you look into a folded tunnel of other dimensions.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float open = 0.0;   // 0 closed, 1 wide open
uniform float grow = 0.0;   // how far the crack has run
uniform float flash = 0.0;
uniform vec3 tint : source_color = vec3(1.0, 0.5, 0.25);

vec3 tunnel(vec2 p, float time) {
	float r = length(p) + 0.001;
	float a = atan(p.y, p.x) + time * 0.25 + 1.2 / (r + 0.35);
	// Fold the angle: a kaleidoscope with ever more mirrors towards the centre.
	float folds = 6.0;
	a = abs(mod(a, TAU / folds) - PI / folds);
	vec2 q = vec2(a * 1.3, 0.35 / r + time * 0.55);
	float n = texture(noise, q * 0.32).r;
	float m = texture(noise, q * vec2(0.9, 0.5) + n * 0.25).b;
	float rings = 0.5 + 0.5 * sin(q.y * 9.0 + n * 6.0);
	vec3 cold = vec3(0.12, 0.32, 1.0);
	vec3 violet = vec3(0.55, 0.12, 0.9);
	vec3 c = mix(cold, violet, n) * pow(m, 3.0) * 1.7;
	c += tint * pow(rings, 6.0) * 0.55 * n;
	c += vec3(0.8, 0.9, 1.0) * smoothstep(0.55, 0.0, r) * 0.9;
	return c * (0.35 + 0.65 * smoothstep(0.0, 0.5, r) + 0.4);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	p.x *= 0.72;
	float y = p.y / max(grow, 0.001);
	float jag = (texture(noise, vec2(p.y * 0.33, 0.21)).g - 0.5) * 0.24 + (texture(noise, vec2(p.y * 1.3, 0.77)).g - 0.5) * 0.08;
	float edge = (texture(noise, vec2(p.y * 0.8, 0.5 + TIME * 0.05)).g - 0.5) * 0.18;
	float shape = max(0.0, 1.0 - y * y);
	float width = shape * (0.012 + open * (0.42 + edge));
	float d = abs(p.x - jag * (1.0 - open * 0.5)) - width;
	float inside = smoothstep(0.004, -0.004, d) * step(abs(y), 1.0);
	float along = smoothstep(1.12, 0.75, abs(y));
	float rim = exp(-abs(d) * 38.0) * along;
	float halo = exp(-max(d, 0.0) * 7.0) * along * grow;
	// Branching lightning around the crack.
	float bolt = texture(noise, p * vec2(0.8, 0.5) + vec2(floor(TIME * 14.0) * 0.137, 0.0)).b;
	float sparks = smoothstep(0.965, 1.0, bolt) * exp(-max(d, 0.0) * 6.0) * along * grow;
	vec3 color = tunnel(p - vec2(jag * 0.5, 0.0), TIME) * inside;
	color += (vec3(0.75, 0.86, 1.0) * rim * 2.2 + mix(vec3(0.3, 0.42, 1.0), tint, 0.35) * halo * 0.55 + vec3(0.8, 0.9, 1.0) * sparks * 1.6);
	color += vec3(1.0, 0.95, 0.9) * flash * halo * 2.0;
	float border = smoothstep(1.0, 0.8, max(abs(UV.x - 0.5), abs(UV.y - 0.5)) * 2.0);
	ALBEDO = color;
	ALPHA = clamp(inside + (rim + halo * 0.5 + sparks) * (1.0 - inside), 0.0, 1.0) * border;
}
