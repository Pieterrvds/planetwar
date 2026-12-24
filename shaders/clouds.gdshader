shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform float amount = 0.7;
uniform float fade = 1.0;
uniform float lightning = 0.0;
varying vec3 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	vec3 w = pow(abs(normalize(spot)), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 p = spot * 0.13;
	float big = texture(noise, p.zy).r * w.x + texture(noise, p.xz + 0.3).r * w.y + texture(noise, p.xy + 0.6).r * w.z;
	p = spot * 0.47 + TIME * 0.002;
	float small = texture(noise, p.zy).r * w.x + texture(noise, p.xz).r * w.y + texture(noise, p.xy).r * w.z;
	float cover = smoothstep(0.56, 0.86, big * 0.72 + small * 0.36);
	ALBEDO = tint;
	// Lightning inside the clouds: every moment another patch lights up.
	float beat = floor(TIME * 2.3);
	vec2 where = vec2(fract(beat * 0.618), fract(beat * 0.371));
	float bolt = smoothstep(0.7, 0.85, texture(noise, spot.xy * 0.09 + where).b + 0.12 * texture(noise, spot.yz * 0.21 + where.yx).r);
	float flick = max(0.0, 1.0 - fract(TIME * 2.3) * 3.0) * (0.6 + 0.4 * sin(TIME * 70.0));
	EMISSION = vec3(0.7, 0.82, 1.0) * bolt * flick * lightning * 2.2;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	// Thin out towards the edge, where you look along the layer.
	ALPHA = cover * amount * fade * smoothstep(0.02, 0.42, dot(NORMAL, VIEW));
}
