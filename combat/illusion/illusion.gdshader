shader_type spatial;
render_mode unshaded, depth_prepass_alpha, cull_back, shadows_disabled;
// Someone made of violet light: brightest round the edge, with slow bands drifting up through them.

uniform vec3 deep_color : source_color = vec3(0.26, 0.1, 0.55);
uniform vec3 edge_color : source_color = vec3(0.86, 0.66, 1.0);
// 1 is steady. Near 0 it is falling apart.
uniform float solid = 1.0;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * 0.006 * sin(place.y * 26.0 - TIME * 7.0) * (2.0 - solid);
}

void fragment() {
	// A few hairs have no normal at all, and normalising nothing would blow out the glow.
	vec3 normal = NORMAL / max(length(NORMAL), 0.001);
	float rim = pow(clamp(1.0 - dot(normal, VIEW), 0.0, 1.0), 1.8);
	float bands = 0.5 + 0.5 * sin(place.y * 34.0 - TIME * 5.0 + sin(place.x * 9.0 + TIME));
	float shade = dot(COLOR.rgb, vec3(0.33));
	ALBEDO = mix(deep_color * (0.5 + 2.2 * sqrt(max(shade, 0.0))), edge_color, clamp(rim + 0.12 * bands, 0.0, 1.0)) * 1.15;
	ALPHA = clamp(0.42 + 0.5 * rim + 0.1 * bands, 0.0, 1.0) * solid;
}
