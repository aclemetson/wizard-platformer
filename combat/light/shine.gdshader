shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// A dome of light: clear in the middle, bright round the edge, with rays running up it.

uniform vec3 tint : source_color = vec3(1.0, 0.82, 0.45);
instance uniform float strength = 1.0;

void fragment() {
	float edge = pow(clamp(1.0 - abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0), 2.2);
	float rays = 0.65 + 0.35 * sin(UV.x * TAU * 18.0 + TIME * 2.0) * sin(UV.x * TAU * 7.0 - TIME * 1.3);
	float low = smoothstep(0.0, 0.5, UV.y);
	ALBEDO = tint * 1.3;
	ALPHA = (0.06 + 0.8 * edge) * rays * mix(0.45, 1.0, low) * strength;
}
