shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// The sun ring of ring.gdshader as paint instead of light, so that it also shows on sunlit stone.
// Filled in a little: all of it is where the blow lands.

uniform vec3 tint : source_color = vec3(1.0, 0.76, 0.36);
instance uniform float strength = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float band = smoothstep(0.80, 0.90, r) * (1.0 - smoothstep(0.93, 0.99, r));
	float thin = smoothstep(0.655, 0.67, r) * (1.0 - smoothstep(0.68, 0.695, r));
	float ray = smoothstep(0.55, 0.95, cos(a * 12.0)) * smoothstep(0.2, 0.62, r) * (1.0 - smoothstep(0.62, 0.65, r));
	ALBEDO = tint * 1.15;
	float inside = 0.28 * (1.0 - smoothstep(0.93, 0.99, r));
	ALPHA = clamp(band + 0.7 * thin + 0.4 * ray + inside, 0.0, 1.0) * strength;
}
