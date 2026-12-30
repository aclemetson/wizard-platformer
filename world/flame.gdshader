shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A soft, licking flame on a quad that turns to face the camera around the vertical axis.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 edge_color : source_color = vec3(0.95, 0.16, 0.01);
uniform vec3 body_color : source_color = vec3(1.0, 0.42, 0.04);
uniform vec3 core_color : source_color = vec3(1.0, 0.85, 0.4);
uniform float brightness = 1.7;

void vertex() {
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	vec3 forward = cross(right, vec3(0.0, 1.0, 0.0));
	mat4 turned = mat4(vec4(right * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(forward, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * turned;
}

void fragment() {
	float height = 1.0 - UV.y;
	float seed = NODE_POSITION_WORLD.x * 3.7 + NODE_POSITION_WORLD.z * 5.1;
	float slow = texture(noise, vec2(UV.x * 0.5 + seed, UV.y * 0.45 + TIME * 0.55)).r - 0.5;
	float fast = texture(noise, vec2(UV.x * 1.1 - seed, UV.y * 0.9 + TIME * 1.1)).r - 0.5;
	float x = (UV.x - 0.5) * 2.0 + (slow * 0.9 + fast * 0.35) * height;
	float width = 0.62 * pow(max(1.0 - height, 0.0), 0.75) * smoothstep(-0.06, 0.24, height);
	float inside = 1.0 - abs(x) / max(width, 0.001) + fast * 0.7 * height;
	float heat = clamp(inside * (1.25 - height * 0.75), 0.0, 1.0);
	vec3 color = mix(edge_color, body_color, smoothstep(0.05, 0.4, heat));
	ALBEDO = mix(color, core_color, smoothstep(0.45, 0.95, heat)) * brightness;
	ALPHA = smoothstep(0.0, 0.22, inside) * smoothstep(0.0, 0.05, width);
}
