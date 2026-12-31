shader_type spatial;
// A beam of sunlight through the leaves: an open cone that adds light and fades at both ends.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.88, 0.58);
uniform float strength = 0.10;
uniform float height = 12.0;

varying float along;

void vertex() {
	along = VERTEX.y / height + 0.5;
}

void fragment() {
	float face = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);
	float ends = smoothstep(0.0, 0.35, along) * smoothstep(1.0, 0.75, along);
	float near = smoothstep(1.5, 6.0, -VERTEX.z);
	ALBEDO = color * strength * face * ends * near * (0.85 + 0.15 * sin(TIME * 0.6 + along * 5.0));
}
