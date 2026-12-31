shader_type spatial;
// Crystals: bright facets, a lit rim and a slow glint that travels across.
uniform float power = 1.0;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float glint = pow(max(sin(at.y * 4.0 + at.x * 3.0 - TIME * 1.6), 0.0), 24.0);
	vec3 tone = COLOR.rgb * vec3(0.18, 0.75, 1.15);
	ALBEDO = tone * 0.5;
	ROUGHNESS = 0.08;
	SPECULAR = 0.8;
	EMISSION = (tone * 0.55 + vec3(0.02, 0.45, 0.85) * edge * 0.6 + vec3(0.5, 0.9, 1.0) * glint * 0.5) * power;
}
