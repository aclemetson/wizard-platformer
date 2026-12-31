// Leaves and grass: painted colours, light shining through, a sway that grows with height, and
// giving way to a mage who walks through.
uniform float sway = 0.08;
uniform float speed = 1.4;
/** Height in metres where the sway is at its full strength. Hanging things sway below 0. */
uniform float full_height = 1.0;
/** How different two plants of the same kind may look. */
uniform float variety = 0.18;
uniform float glow_through = 0.35;
/** How far from a mage these plants start to give way, in metres. 0 is not at all. */
uniform float rustle_reach = 0.0;
/** How far the top is pushed aside, in metres. */
uniform float rustle_push = 0.3;
// Party keeps these up to date: where the mage is, and how fast they move from 0 to 1 (in w).
global uniform vec4 mage_in_plants;

varying float shade;
#ifdef SEE_THROUGH
varying vec3 place;
#endif

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bend = clamp(abs(VERTEX.y) / full_height, 0.0, 1.0);
	float wind = sin(TIME * speed + at.x * 0.35 + at.z * 0.27) + 0.4 * sin(TIME * speed * 2.7 + at.x * 1.3 + at.y);
	vec3 push = vec3(wind, 0.0, wind * 0.6) * sway * bend * bend;
	if (rustle_reach > 0.0) {
		vec3 away = root - mage_in_plants.xyz;
		float near = 1.0 - smoothstep(0.25, 1.0, length(away.xz) / rustle_reach);
		near *= 1.0 - smoothstep(1.0, 2.0, abs(away.y));
		vec2 aside = away.xz / max(length(away.xz), 0.05);
		// Pressed aside while a mage is there, and shaking while they walk through.
		float shake = 0.45 * mage_in_plants.w * sin(TIME * 17.0 + dot(root.xz, vec2(3.1, 4.7)) + at.y * 2.0);
		vec2 give = (aside * (0.55 + 0.45 * mage_in_plants.w) + vec2(-aside.y, aside.x) * shake) * near * rustle_push * bend;
		push += vec3(give.x, -0.35 * length(give), give.y);
	}
	// Plants are only turned and scaled evenly, so this is the inverse, and far cheaper.
	mat3 turn = mat3(MODEL_MATRIX);
	VERTEX += push * turn / dot(turn[0], turn[0]);
#ifdef SEE_THROUGH
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#endif
	shade = 1.0 + variety * (fract(sin(dot(root.xz, vec2(12.99, 78.23))) * 43758.5) * 2.0 - 1.0);
}

void fragment() {
#ifdef SEE_THROUGH
	// Leaves right against the camera, or between it and the mage, turn see-through.
	vec3 line = mage_in_plants.xyz + vec3(0.0, 0.9, 0.0) - CAMERA_POSITION_WORLD;
	vec3 offset = place - CAMERA_POSITION_WORLD;
	float along = dot(offset, line) / max(dot(line, line), 0.01);
	float beside = length(offset - line * clamp(along, 0.0, 1.0));
	float seen = max(smoothstep(0.5, 1.0, beside), smoothstep(0.75, 0.88, along));
	seen = min(seen, smoothstep(0.5, 1.3, length(offset)));
	if (seen < 0.999 && seen < fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) + 0.001) {
		discard;
	}
#endif
	// Both sides are lit as if seen from outside the plant, which keeps clumps soft.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = COLOR.rgb * shade;
	ROUGHNESS = 0.85;
	BACKLIGHT = COLOR.rgb * glow_through;
}
