shader_type spatial;
render_mode cull_back;
// A short cloak that hangs over the arms: where an arm lifts, it lies on the sleeve instead of
// letting it through. HairFollow says where the arms are.

uniform float roughness : hint_range(0.0, 1.0) = 0.6;
uniform float rim : hint_range(0.0, 1.0) = 0.2;
uniform vec3 backlight : source_color = vec3(0.0);
uniform sampler2D weave : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float weave_depth = 0.0;
uniform float weave_scale = 15.0;
// How far above the sleeve it lies.
uniform float above = 0.006;
// How much room there is for what lies on each other.
uniform float layers = 0.035;
// Shoulder, elbow and wrist in the skeleton, and how thick the sleeve is there.
// Numbered like in hair.gdshader, since one mesh can wear both.
instance uniform vec4 arm_l1 : instance_index(2);
instance uniform vec4 arm_l2 : instance_index(3);
instance uniform vec4 arm_l3 : instance_index(4);
instance uniform vec4 arm_r1 : instance_index(5);
instance uniform vec4 arm_r2 : instance_index(6);
instance uniform vec4 arm_r3 : instance_index(7);

const float HEM = 0.24;
const float MOST = 0.22;

varying vec3 weave_at;
varying vec3 weave_much;

vec3 over(vec3 at, vec4 from, vec4 to, vec3 middle) {
	vec3 along = to.xyz - from.xyz;
	float size = length(along);
	if (size < 0.001) {
		return at;
	}
	along /= size;
	// Out and up, but straight off the arm.
	vec3 out_way = vec3(at.x - middle.x, 0.0, at.z - middle.z);
	out_way = out_way / max(length(out_way), 0.001) + vec3(0.0, 0.5, 0.0);
	out_way = normalize(out_way - along * dot(out_way, along) + vec3(0.0, 0.0001, 0.0));
	vec3 off = at - from.xyz;
	float part = dot(off, along) / size;
	float beside = abs(dot(off, cross(along, out_way)));
	float thick = mix(from.w, to.w, clamp(part, 0.0, 1.0)) + above;
	float top = sqrt(max(thick * thick - beside * beside, 0.0));
	// Leaves that lay on each other still do, only closer.
	float high = dot(off, out_way) - top - layers;
	float need = high < 0.0 ? min(layers * exp(high / 0.07) - layers - high, MOST) : 0.0;
	// The cloth comes down again beside the arm, and before and after it.
	need *= 1.0 - smoothstep(thick * 0.9, thick * 1.7, beside);
	need *= smoothstep(-0.25, 0.1, part) * (1.0 - smoothstep(1.0, 1.25, part));
	return at + out_way * need;
}

void vertex() {
	vec3 middle = (arm_l1.xyz + arm_r1.xyz) * 0.5;
	float hangs = smoothstep(middle.y - HEM - 0.04, middle.y - HEM, VERTEX.y);
	if (arm_l1.w > 0.0 && hangs > 0.0) {
		vec4 arm1 = VERTEX.x > middle.x ? arm_l1 : arm_r1;
		vec4 arm2 = VERTEX.x > middle.x ? arm_l2 : arm_r2;
		vec4 arm3 = VERTEX.x > middle.x ? arm_l3 : arm_r3;
		// The lower arm comes out from under it a third of the way down.
		vec3 lies = over(VERTEX, arm1, arm2, middle);
		lies = over(lies, arm2, mix(arm2, arm3, 0.35), middle);
		VERTEX = mix(VERTEX, lies, hangs);
	}
	weave_much = pow(abs(NORMAL), vec3(4.0));
	weave_much /= dot(weave_much, vec3(1.0));
	weave_at = VERTEX * weave_scale;
	TANGENT = normalize(vec3(0.0, 0.0, -1.0) * abs(NORMAL.x) + vec3(1.0, 0.0, 0.0) * abs(NORMAL.y) + vec3(1.0, 0.0, 0.0) * abs(NORMAL.z));
	BINORMAL = normalize(vec3(0.0, 1.0, 0.0) * abs(NORMAL.x) + vec3(0.0, 0.0, -1.0) * abs(NORMAL.y) + vec3(0.0, 1.0, 0.0) * abs(NORMAL.z));
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = roughness;
	RIM = rim;
	RIM_TINT = 0.7;
	BACKLIGHT = backlight;
	if (weave_depth > 0.0) {
		NORMAL_MAP = texture(weave, weave_at.xy).xyz * weave_much.z + texture(weave, weave_at.xz).xyz * weave_much.y
			+ texture(weave, weave_at.zy * vec2(-1.0, 1.0)).xyz * weave_much.x;
		NORMAL_MAP_DEPTH = weave_depth;
	}
}
