shader_type spatial;
// Drifting mist that fills a box, softer towards its top and sides.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.45, 0.95, 0.8, 0.5);
uniform vec3 size = vec3(4.0, 4.0, 0.4);
uniform float drift = 0.5;
/** How much of the height fades out at the top. */
uniform float soft_top = 0.2;

varying vec3 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	// Turned, and bent by itself, so that no straight lines show.
	vec2 p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * vec2(at.x + at.z, at.y) * 1.1;
	p += 0.8 * vec2(sin(p.y * 1.7 + TIME * 0.5), sin(p.x * 1.9 - TIME * 0.4));
	float swirl = noise(p + vec2(TIME * drift * 0.4, -TIME * drift)) * 0.6
		+ noise(p * 2.3 + vec2(-TIME * drift * 0.7, -TIME * drift * 1.6)) * 0.4;
	float height = at.y / size.y + 0.5;
	float fade = smoothstep(1.0, 1.0 - soft_top, height + (swirl - 0.5) * soft_top);
	ALBEDO = color.rgb * (0.65 + 0.9 * swirl);
	ALPHA = color.a * fade * smoothstep(0.15, 0.75, swirl);
}
