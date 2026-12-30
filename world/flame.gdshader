shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Ember's fire: clean-edged tongues around a pale heart. The quad turns to face the camera
// around its own Y axis, so a flame can stand up, stream behind a fireball or fly as a particle.

uniform vec3 tip_color : source_color = vec3(0.86, 0.15, 0.03);
uniform vec3 body_color : source_color = vec3(1.0, 0.42, 0.13);
uniform vec3 core_color : source_color = vec3(1.0, 0.86, 0.5);
uniform float brightness = 1.35;
uniform float speed = 1.0;
// A single tongue, for particles.
uniform bool lone = false;
instance uniform float seed = 0.0;

varying float shift;
varying float age;

void vertex() {
	float tall = length(MODEL_MATRIX[1].xyz);
	vec3 up = MODEL_MATRIX[1].xyz / max(tall, 0.0001);
	vec3 right = normalize(cross(up, CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz) + vec3(0.00001));
	mat4 turned = mat4(vec4(right * length(MODEL_MATRIX[0].xyz), 0.0), vec4(up * tall, 0.0),
		vec4(cross(right, up), 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * turned;
	shift = seed + float(INSTANCE_ID) * 2.4;
	age = lone ? INSTANCE_CUSTOM.y : 0.0;
}

// How far inside a teardrop a point is. Below zero is outside.
float tongue(vec2 p, float x, float tall, float width, float phase) {
	float t = p.y / tall;
	if (t <= 0.0 || t >= 1.0) {
		return -1.0;
	}
	float time = TIME * speed;
	float bend = 0.13 * t * t * sin(t * 4.2 - time * 7.0 + phase) + 0.05 * t * sin(time * 11.0 + phase * 1.7);
	return width * 2.7 * sqrt(t) * pow(1.0 - t, 1.15) - abs(p.x - x - bend);
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 0.8, 1.0 - UV.y);
	float time = TIME * speed;
	float flame;
	float core;
	if (lone) {
		flame = tongue(p, 0.0, 0.96, 0.25, shift);
		core = tongue(p - vec2(0.0, 0.05), 0.0, 0.55, 0.13, shift) - age * 0.3;
	} else {
		float breathe = 0.05 * sin(time * 5.3 + shift);
		flame = tongue(p, 0.02, 0.94 + breathe, 0.2, shift);
		flame = max(flame, tongue(p, -0.155, 0.7 - breathe, 0.135, shift + 2.1));
		flame = max(flame, tongue(p, 0.165, 0.56 + breathe, 0.135, shift + 4.4));
		core = tongue(p - vec2(0.0, 0.04), 0.01, 0.54 + breathe, 0.115, shift + 0.5);
	}
	float edge = max(fwidth(flame), 0.004);
	vec3 color = mix(body_color, tip_color, smoothstep(0.25, 0.95, p.y + age * 0.6));
	color = mix(color, core_color, smoothstep(0.0, edge + 0.02, core));
	ALBEDO = color * brightness;
	ALPHA = smoothstep(0.0, edge, flame);
}
