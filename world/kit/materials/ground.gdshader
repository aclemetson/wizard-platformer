shader_type spatial;
// Terrain: painted earth and moss on the flat, bare rock where it is steep.
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 rock_dark : source_color = vec3(0.13, 0.16, 0.14);
uniform vec3 rock_light : source_color = vec3(0.40, 0.42, 0.36);

varying vec3 at;
varying vec3 up;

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
	up = NORMAL;
}

void fragment() {
	vec3 n = normalize(up);
	float patches = noise(at.xz * 0.9) * 0.6 + noise(at.xz * 3.7) * 0.4;
	// Uneven layers of stone, with dark seams between them.
	float layer = at.y * 0.9 + noise(at.xz * 0.35) * 1.6;
	float seam = smoothstep(0.0, 0.16, abs(fract(layer) - 0.5));
	float side = (noise(vec2((at.x + at.z) * 0.8, at.y * 1.1)) * 0.6 + noise(vec2((at.x - at.z) * 2.6, at.y * 3.4)) * 0.4) * (0.45 + 0.55 * seam);
	float steep = smoothstep(0.78, 0.55, n.y + (patches - 0.5) * 0.30);
	vec3 soil = COLOR.rgb * (0.70 + 0.65 * patches);
	vec3 rock = mix(rock_dark, rock_light, side);
	// Moss hangs over the top of the rock in drips.
	float drip = noise(vec2((at.x + at.z) * 1.3, at.y * 0.35)) * 0.7 + noise(vec2((at.x - at.z) * 0.4, at.y * 0.8)) * 0.5;
	rock = mix(rock, mix(vec3(0.035, 0.085, 0.025), vec3(0.09, 0.19, 0.04), patches), smoothstep(0.50, 0.78, drip + n.y * 0.45 - 0.05));
	ALBEDO = mix(soil, rock, steep);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	vec3 a = texture(grain, at.xz * 0.45).xyz;
	vec3 b = texture(grain, vec2(at.x + at.z, at.y) * 0.4).xyz;
	vec3 bump = mix(a, b, steep) * 2.0 - 1.0;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump.x, 0.0, bump.y, 0.0)).xyz * mix(0.2, 0.45, steep));
}
