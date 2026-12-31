shader_type spatial;
render_mode cull_back;
// Hair and beards. The roots go with the head, the ends stay on the chest, and nothing sinks into
// the clothes. HairFollow says where the chest is; without it this is plain painted hair.
// HairFollow.bend() does the same sums for the tests: change them together.

uniform float roughness : hint_range(0.0, 1.0) = 0.5;
uniform float specular : hint_range(0.0, 1.0) = 0.5;
uniform float rim : hint_range(0.0, 1.0) = 0.4;
uniform float rim_tint : hint_range(0.0, 1.0) = 0.8;

uniform bool follows = false;
uniform sampler3D around : filter_linear, repeat_disable;
uniform vec3 corner;
uniform vec3 size = vec3(1.0);
uniform float loose;
uniform float rests;
uniform float top;
// From the head to the pose the model was made in.
uniform mat4 head_rest;
uniform mat4 head_rest_back;
// Where the chest went, as the head sees it.
instance uniform vec4 chest_turn : instance_index(0) = vec4(0.0, 0.0, 0.0, 1.0);
instance uniform vec3 chest_shift : instance_index(1) = vec3(0.0);
// Shoulder, elbow and wrist as the head sees them, and how thick the arm is there.
instance uniform vec4 arm_l1 : instance_index(2);
instance uniform vec4 arm_l2 : instance_index(3);
instance uniform vec4 arm_l3 : instance_index(4);
instance uniform vec4 arm_r1 : instance_index(5);
instance uniform vec4 arm_r2 : instance_index(6);
instance uniform vec4 arm_r3 : instance_index(7);

const float REACH = 0.064;
const float SOFT = 0.014;
const float LEAST = 0.003;

vec3 turned(vec4 q, vec3 v) {
	return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v);
}

vec4 part_of(vec4 q, float part) {
	q *= q.w < 0.0 ? -1.0 : 1.0;
	float side = length(q.xyz);
	float angle = atan(side, q.w) * part;
	return vec4(side > 0.00001 ? q.xyz / side * sin(angle) : vec3(0.0), cos(angle));
}

float clothes(vec3 at) {
	return (texture(around, (at - corner) / size).r * 2.0 - 1.0) * REACH;
}

vec3 way_out(vec3 at) {
	const vec2 a = vec2(1.0, -1.0) * 0.006;
	return normalize(a.xyy * clothes(at + a.xyy) + a.yyx * clothes(at + a.yyx)
		+ a.yxy * clothes(at + a.yxy) + a.xxx * clothes(at + a.xxx) + vec3(0.0, 1e-8, 0.0));
}

vec3 off_arm(vec3 at, vec4 from, vec4 to) {
	vec3 along = to.xyz - from.xyz;
	float part = clamp(dot(at - from.xyz, along) / max(dot(along, along), 0.0001), 0.0, 1.0);
	vec3 away = at - from.xyz - along * part;
	float far = max(length(away), 0.0001);
	float thick = mix(from.w, to.w, part);
	// Hair deep in the arm keeps its order too.
	return far < thick ? at + away / far * (thick - far) * (1.0 - 0.15 * (1.0 - far / thick)) : at;
}

void vertex() {
	float height = follows ? (head_rest * vec4(VERTEX, 1.0)).y : 1000.0;
	// Most hair is up on the head, and stays there.
	if (height < top) {
		float part = loose > 0.0 ? 1.0 - smoothstep(rests, loose, height) : 0.0;
		vec4 turn = part_of(chest_turn, part);
		vec3 at = turned(turn, VERTEX) + chest_shift * part;
		NORMAL = turned(turn, NORMAL);
		at = off_arm(off_arm(at, arm_l1, arm_l2), arm_l2, arm_l3);
		at = off_arm(off_arm(at, arm_r1, arm_r2), arm_r2, arm_r3);
		vec4 back = vec4(-chest_turn.xyz, chest_turn.w);
		vec3 lies = (head_rest * vec4(turned(back, at - chest_shift), 1.0)).xyz;
		vec3 inside = (lies - corner) / size;
		if (all(greaterThan(inside, vec3(0.0))) && all(lessThan(inside, vec3(1.0)))) {
			float near = clothes(lies);
			if (near < SOFT) {
				// The deeper it was, the closer it lies: locks keep their order.
				float goal = LEAST + (SOFT - LEAST) * exp((near - SOFT) / (SOFT - LEAST));
				for (int i = 0; i < 4 && near < goal - 0.0005; i++) {
					lies += way_out(lies) * (goal - near);
					near = clothes(lies);
				}
				at = turned(chest_turn, (head_rest_back * vec4(lies, 1.0)).xyz) + chest_shift;
			}
		}
		VERTEX = at;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = roughness;
	SPECULAR = specular;
	RIM = rim;
	RIM_TINT = rim_tint;
}
