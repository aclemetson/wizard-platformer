shader_type spatial;
// Old plaster: blotches, damp and moss near the ground, streaks of rain, cracks, and places where
// it has come off and shows the bricks. Every building ages differently.
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float age : hint_range(0.0, 1.0) = 0.5;
uniform vec3 brick_dark : source_color = vec3(0.30, 0.17, 0.13);
uniform vec3 brick_light : source_color = vec3(0.55, 0.33, 0.25);
uniform vec3 mortar : source_color = vec3(0.50, 0.46, 0.40);

varying vec3 at;
varying vec3 facing;
varying flat float building;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// How loose the plaster is. It comes off low down first.
float looseness(vec2 p, float height) {
	return noise(p * 0.75 + 31.0) * 0.72 + noise(p * 4.3) * 0.20 + noise(p * 11.0) * 0.08
			+ 0.10 * smoothstep(2.2, 0.4, height);
}

void vertex() {
	at = VERTEX;
	facing = NORMAL;
	building = floor(hash(floor(MODEL_MATRIX[3].xz * 3.0)) * 90.0);
}

void fragment() {
	float along = abs(facing.x) > 0.5 ? at.z + 13.0 : at.x;
	vec2 p = vec2(along + building * 3.7 + (facing.x + facing.z) * 5.0, at.y);
	float blotch = noise(p * 0.8) * 0.6 + noise(p * 2.9) * 0.4;
	vec3 plaster = COLOR.rgb * (0.70 + 0.50 * blotch);

	float streak = noise(vec2(p.x * 6.0, p.y * 0.4)) * 0.65 + noise(vec2(p.x * 15.0, p.y * 0.7)) * 0.35;
	plaster *= 1.0 - 0.75 * age * smoothstep(0.52, 0.85, streak);
	float damp = smoothstep(1.6 + 1.1 * noise(vec2(p.x * 1.3, 4.0)), 0.35, at.y + 0.4 * blotch);
	plaster = mix(plaster, plaster * vec3(0.46, 0.52, 0.34), damp * (0.4 + age));

	float bend = noise(p * 2.2) * 1.3;
	float crack = abs(noise(p * 1.1 + bend + 7.0) - 0.5);
	crack = (1.0 - smoothstep(0.003, 0.011, crack)) * smoothstep(0.50, 0.62, noise(p * 0.6 + 50.0));
	plaster *= 1.0 - 0.6 * crack;

	float edge = mix(0.86, 0.60, age);
	float loose = looseness(p, at.y);
	float bare = smoothstep(edge, edge + 0.012, loose);
	// The plaster is thick, so it throws a thin shadow on the bricks below it.
	float above = smoothstep(edge, edge + 0.012, looseness(p + vec2(0.012, 0.035), at.y + 0.035));
	plaster = mix(plaster, plaster * 1.18, smoothstep(edge - 0.03, edge, loose));

	vec2 course = vec2(p.x / 0.30, at.y / 0.105);
	course.x += 0.5 * mod(floor(course.y), 2.0);
	vec2 inside = abs(fract(course) - 0.5);
	float joint = max(smoothstep(0.44, 0.48, inside.x), smoothstep(0.38, 0.45, inside.y));
	vec3 bricks = mix(brick_dark, brick_light, hash(floor(course) + building)) * (0.75 + 0.5 * blotch);
	bricks = mix(bricks, mortar * 0.55, joint) * mix(0.42, 1.0, above);

	ALBEDO = mix(plaster, bricks, bare);
	ROUGHNESS = 0.93;
	SPECULAR = 0.25;
	vec3 bump = texture(grain, p * 0.7).xyz * 2.0 - 1.0;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump.x, bump.y, bump.x, 0.0)).xyz * 0.16);
}
