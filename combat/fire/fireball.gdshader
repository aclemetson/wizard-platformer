shader_type spatial;
render_mode unshaded, shadows_disabled;
// The ball at the front of a fireball: the flame's colours in rings, with a boiling edge.

uniform vec3 tip_color : source_color = vec3(0.86, 0.15, 0.03);
uniform vec3 body_color : source_color = vec3(1.0, 0.42, 0.13);
uniform vec3 core_color : source_color = vec3(1.0, 0.86, 0.5);
uniform float brightness = 1.35;

void vertex() {
	vec3 p = NORMAL * 5.0;
	float boil = sin(p.x + TIME * 19.0) * sin(p.y * 1.3 - TIME * 23.0) + sin(p.z * 1.7 + TIME * 17.0) * 0.6;
	VERTEX *= 1.0 + 0.09 * boil;
}

void fragment() {
	float facing = dot(normalize(NORMAL), VIEW);
	vec3 color = mix(tip_color, body_color, smoothstep(0.25, 0.4, facing));
	ALBEDO = mix(color, core_color, smoothstep(0.66, 0.74, facing)) * brightness;
}
