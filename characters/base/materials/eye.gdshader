shader_type spatial;
// A whole eye on one ball that looks along +Z: a wet cornea over an iris that lies deeper, a dark ring
// round it, and a white that is never quite white.

uniform vec3 iris_inner : source_color = vec3(0.95, 0.60, 0.15);
uniform vec3 iris_outer : source_color = vec3(0.55, 0.20, 0.04);
uniform vec3 ring : source_color = vec3(0.12, 0.04, 0.02);
uniform vec3 white : source_color = vec3(0.97, 0.95, 0.92);
uniform vec3 veins : source_color = vec3(0.80, 0.48, 0.42);
uniform float iris_size : hint_range(0.2, 0.8) = 0.54;
uniform float pupil_size : hint_range(0.1, 0.8) = 0.36;
uniform float depth : hint_range(0.0, 0.4) = 0.16;
uniform float glow : hint_range(0.0, 2.0) = 0.0;

varying vec3 spot;
varying vec3 seen_from;

float hash(float n) {
	return fract(sin(n * 91.7) * 4375.5);
}

float strands(float angle, float count) {
	float a = angle / TAU * count;
	return mix(hash(mod(floor(a), count)), hash(mod(floor(a) + 1.0, count)), smoothstep(0.0, 1.0, fract(a)));
}

void vertex() {
	spot = normalize(VERTEX);
	seen_from = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX;
}

void fragment() {
	vec3 p = normalize(spot);
	vec3 look = normalize(seen_from);
	// The iris lies behind the cornea, so it shifts with the angle it is seen from.
	vec2 at = p.xy - look.xy / max(look.z, 0.35) * depth * smoothstep(iris_size * 1.25, 0.0, length(p.xy));
	float r = length(at) / iris_size;
	float angle = atan(at.y, at.x) + PI;
	float fibre = strands(angle, 90.0) * 0.6 + strands(angle + r * 0.25, 37.0) * 0.4;
	float edge = max(fwidth(r), 0.004);
	vec3 iris = mix(iris_inner, iris_outer, smoothstep(0.35, 0.95, r + (fibre - 0.5) * 0.35));
	iris *= 0.55 + 0.55 * fibre;
	// Light coming in from above gathers at the bottom of the iris.
	iris *= 1.0 + 0.75 * smoothstep(0.35, -0.9, at.y / iris_size) - 0.35 * smoothstep(0.1, 1.0, at.y / iris_size);
	iris = mix(iris, ring, smoothstep(0.74, 1.0, r) * 0.85);
	iris = mix(iris, vec3(0.006, 0.004, 0.004), 1.0 - smoothstep(pupil_size - 0.05, pupil_size + 0.03, r));
	float out_there = smoothstep(0.55, 0.98, length(p.xy));
	vec3 ball = mix(white, veins, out_there * 0.55);
	ball *= 1.0 - 0.22 * smoothstep(0.10, 0.62, p.y);
	float is_white = smoothstep(1.0 - edge - 0.05, 1.0 + edge + 0.05, r) * step(0.0, p.z);
	is_white = p.z < 0.0 ? 1.0 : is_white;
	ALBEDO = mix(iris, ball, is_white);
	EMISSION = iris * glow * (1.0 - is_white);
	ROUGHNESS = mix(0.09, 0.2, is_white);
	SPECULAR = 0.35;
	SSS_STRENGTH = 0.25 * is_white;
}
