shader_type spatial;
render_mode cull_back, depth_draw_opaque;
// See-through jelly: thin and clear in the middle, where the glow inside shows, thick at the edge.

uniform vec3 glow_color : source_color = vec3(1.0, 0.25, 0.6);
instance uniform vec3 tint : source_color = vec3(1.0);
instance uniform float glow = 1.0;

void vertex() {
	float wave = sin(VERTEX.y * 11.0 - TIME * 4.0 + VERTEX.x * 5.0) * sin(VERTEX.z * 7.0 + TIME * 2.6);
	VERTEX += NORMAL * 0.012 * wave * smoothstep(0.0, 0.25, VERTEX.y);
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - facing, 2.0);
	ALBEDO = COLOR.rgb * tint * mix(0.75, 1.25, edge);
	ROUGHNESS = 0.1;
	SPECULAR = 0.6;
	EMISSION = glow_color * pow(facing, 4.0) * 0.22 * glow + ALBEDO * (0.12 + 0.35 * edge);
	ALPHA = mix(0.5, 0.94, edge);
}
