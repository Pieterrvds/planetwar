shader_type spatial;
// People. Colours as in model.gdshader, but arms, legs and head move by themselves.
// UV2.x = which part of the body, UV2.y = 1 for something that is held in the hand.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
// x = where in the step, y = walking, z = working, w = scared. All from 0 to 1, except the step.
instance uniform vec4 act = vec4(0.0);
varying vec3 spot;

vec3 turn_x(vec3 v, float a) {
	return vec3(v.x, v.y * cos(a) - v.z * sin(a), v.y * sin(a) + v.z * cos(a));
}

vec3 turn_y(vec3 v, float a) {
	return vec3(v.x * cos(a) + v.z * sin(a), v.y, v.z * cos(a) - v.x * sin(a));
}

vec3 turn_z(vec3 v, float a) {
	return vec3(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a), v.z);
}

void vertex() {
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	spot = VERTEX;
	int part = int(UV2.x + 0.5);
	float step_on = act.x;
	float walk = act.y;
	float work = act.z;
	float fear = act.w;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	float side = (part == 1 || part == 3) ? -1.0 : 1.0;
	float at = step_on + (side < 0.0 ? 0.0 : PI);
	float swing = sin(at) * 0.52 * walk;
	if (part == 1 || part == 2) {
		// The leg that comes forward bends its knee.
		float bend = (0.06 + 0.95 * pow(max(0.0, cos(at)), 1.5)) * walk + 0.12 * work;
		float low = smoothstep(0.061, 0.047, v.y);
		vec3 knee = vec3(0.0, 0.054, 0.0);
		v = turn_x(v - knee, -bend * low) + knee;
		n = turn_x(n, -bend * low);
		vec3 hip = vec3(0.0, 0.098, 0.0);
		v = turn_x(v - hip, swing + 0.06 * work) + hip;
		n = turn_x(n, swing);
	} else if (part == 3 || part == 4) {
		float arm = -swing * 0.95 + 0.05;
		float bend = 0.22 + 0.55 * walk + 0.3 * max(0.0, -swing);
		// Working: one hand holds on, the other one swings the tool.
		float hit = 0.5 + 0.5 * sin(step_on);
		arm = mix(arm, side > 0.0 ? 0.55 + 1.1 * hit * hit : 0.75, work);
		bend = mix(bend, side > 0.0 ? 1.25 - 0.55 * hit : 0.95, work);
		arm = mix(arm, 2.75 + 0.22 * sin(step_on * 1.5 + side), fear);
		bend = mix(bend, 0.35, fear);
		float low = max(UV2.y, smoothstep(0.133, 0.12, v.y));
		vec3 elbow = vec3(0.045 * side, 0.1265, 0.0);
		v = turn_x(v - elbow, bend * low) + elbow;
		n = turn_x(n, bend * low);
		vec3 shoulder = vec3(0.0375 * side, 0.1605, 0.0);
		v = turn_z(turn_x(v - shoulder, arm), side * (0.04 + 0.3 * fear)) + shoulder;
		n = turn_z(turn_x(n, arm), side * (0.04 + 0.3 * fear));
	} else if (part == 5) {
		// A coat or a dress makes room for the legs.
		float down = clamp((0.105 - v.y) * 22.0, 0.0, 1.0);
		v.z *= 1.0 + down * 0.55 * abs(sin(step_on)) * walk;
		v.x += down * 0.004 * sin(step_on) * walk;
	} else if (part == 6) {
		// Looking around while standing still.
		float look = 0.55 * sin(TIME * 0.45 + step_on) * smoothstep(0.2, 0.6, abs(sin(TIME * 0.23 + step_on * 0.7))) * (1.0 - walk) * (1.0 - work);
		float nod = 0.08 * work - 0.22 * fear;
		vec3 neck = vec3(0.0, 0.176, 0.0);
		v = turn_y(turn_x(v - neck, -nod), look) + neck;
		n = turn_y(turn_x(n, -nod), look);
	}
	if (part != 1 && part != 2) {
		// Breathing, leaning into the walk and turning the shoulders against the legs.
		float up = smoothstep(0.1, 0.15, v.y);
		if (part == 0) {
			v.z *= 1.0 + 0.025 * sin(TIME * 2.1 + step_on) * smoothstep(0.11, 0.14, v.y) * smoothstep(0.17, 0.15, v.y);
		}
		float lean = -(0.09 * walk + 0.2 * work);
		vec3 waist = vec3(0.0, 0.1, 0.0);
		v = turn_y(turn_x(v - waist, lean * up), -sin(step_on) * 0.12 * walk * up) + waist;
		n = turn_y(turn_x(n, lean * up), -sin(step_on) * 0.12 * walk * up);
	}
	v.y += walk * 0.0045 * cos(step_on * 2.0) - 0.002 * walk;
	VERTEX = v;
	NORMAL = n;
}

void fragment() {
	// A fine weave in the cloth.
	float cloth = texture(noise, spot.xy * 6.0 + spot.z * 3.0).g * 0.6 + texture(noise, spot.zy * 14.0).g * 0.4;
	ALBEDO = COLOR.rgb * mix(0.86, 1.1, cloth) * (1.0 - UV.x * 0.7);
	EMISSION = COLOR.rgb * UV.x * 1.5;
	SPECULAR = mix(0.2, 0.75, UV.y);
	ROUGHNESS = mix(0.88, 0.32, UV.y);
	// A soft rim keeps small people readable against the ground.
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION += COLOR.rgb * rim * 0.25;
}
