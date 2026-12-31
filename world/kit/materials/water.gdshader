shader_type spatial;
// Still or running water: two layers of ripples, bright where it catches the sky.
render_mode cull_disabled, specular_schlick_ggx;

uniform vec3 deep : source_color = vec3(0.03, 0.14, 0.13);
uniform vec3 shine : source_color = vec3(0.42, 0.68, 0.62);
uniform vec2 flow = vec2(0.05, 0.02);
uniform float scale = 0.7;
uniform float see_through : hint_range(0.0, 1.0) = 0.25;
/** 1 for a waterfall: streaks and foam. */
uniform float falling : hint_range(0.0, 1.0) = 0.0;

varying vec3 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mix(at.xz * scale, vec2((at.x + at.z) * 1.6, at.y * 0.35 + TIME * 1.6), falling);
	float a = noise(p * 2.0 + TIME * flow * 10.0);
	float b = noise(p * 3.1 - TIME * flow.yx * 9.0 + 7.0);
	float ripple = smoothstep(0.62, 0.72, (a + b) * 0.55 + 0.08);
	float foam = smoothstep(0.42, 0.75, a * 0.6 + b * 0.4) * falling;
	float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep, shine, clamp(ripple * 0.35 + edge * 0.55 + foam, 0.0, 1.0)) + foam * 0.35;
	ROUGHNESS = 0.12 + foam * 0.6;
	NORMAL = normalize(NORMAL + vec3(a - 0.5, 0.0, b - 0.5) * 0.35);
	ALPHA = mix(1.0 - see_through + edge * see_through, 0.72 + 0.28 * foam, falling);
}
