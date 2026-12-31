shader_type spatial;
render_mode sss_mode_skin, cull_disabled;
// Skin painted on a texture. The detail map holds roughness (red), pores and lip lines (green) and
// how far light shines through (blue).

uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_default_white, filter_linear_mipmap_anisotropic;
uniform float bump : hint_range(0.0, 2.0) = 0.45;
uniform float scatter : hint_range(0.0, 1.0) = 0.4;
// Pushed by MageFace: blood rises to the cheeks.
uniform float blush : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 more = texture(detail, UV).rgb;
	vec3 color = texture(skin, UV).rgb;
	ALBEDO = mix(color, color * vec3(1.05, 0.72, 0.70), blush * more.b);
	ROUGHNESS = more.r;
	// Fully rough marks the inside of the mouth, which catches no light at all.
	float inside = smoothstep(0.74, 0.95, more.r);
	SPECULAR = 0.22 * (1.0 - inside);
	AO = 1.0 - inside;
	AO_LIGHT_AFFECT = 1.0;
	SSS_STRENGTH = scatter * (0.7 + 0.6 * more.b);
	if (!FRONT_FACING) {
		// The inside of the head, seen through the mouth.
		ALBEDO = vec3(0.03, 0.005, 0.005);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		SSS_STRENGTH = 0.0;
	}
	// Bumps without tangents, from how the height changes across the screen.
	vec3 across = dFdx(VERTEX);
	vec3 down = dFdy(VERTEX);
	vec3 r1 = cross(down, NORMAL);
	vec3 r2 = cross(NORMAL, across);
	float area = dot(across, r1);
	vec2 slope = vec2(dFdx(more.g), dFdy(more.g)) * bump * 0.0016
			* smoothstep(0.15, 0.5, dot(NORMAL, VIEW));
	vec3 push = sign(area) * (slope.x * r1 + slope.y * r2);
	if (abs(area) > 1e-12) {
		NORMAL = normalize(abs(area) * NORMAL - push);
	}
}
