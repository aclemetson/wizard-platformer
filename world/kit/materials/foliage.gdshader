shader_type spatial;
// Leaves and grass: painted colours, light shining through, and a sway that grows with height.
render_mode cull_disabled, specular_disabled;

uniform float sway = 0.08;
uniform float speed = 1.4;
/** Height in metres where the sway is at its full strength. Hanging things sway below 0. */
uniform float full_height = 1.0;
/** How different two plants of the same kind may look. */
uniform float variety = 0.18;
uniform float glow_through = 0.35;
/** Plants whose foot is this close to the camera shrink away, so they never block the view. */
uniform float clear_view = 0.0;

varying float shade;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bend = clamp(abs(VERTEX.y) / full_height, 0.0, 1.0);
	float wind = sin(TIME * speed + at.x * 0.35 + at.z * 0.27) + 0.4 * sin(TIME * speed * 2.7 + at.x * 1.3 + at.y);
	vec3 push = vec3(wind, 0.0, wind * 0.6) * sway * bend * bend;
	// Plants are only turned and scaled evenly, so this is the inverse, and far cheaper.
	mat3 turn = mat3(MODEL_MATRIX);
	VERTEX += push * turn / dot(turn[0], turn[0]);
	if (clear_view > 0.0) {
		VERTEX *= smoothstep(clear_view * 0.45, clear_view, distance(root, CAMERA_POSITION_WORLD));
	}
	shade = 1.0 + variety * (fract(sin(dot(root.xz, vec2(12.99, 78.23))) * 43758.5) * 2.0 - 1.0);
}

void fragment() {
	// Both sides are lit as if seen from outside the plant, which keeps clumps soft.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = COLOR.rgb * shade;
	ROUGHNESS = 0.85;
	BACKLIGHT = COLOR.rgb * glow_through;
}
