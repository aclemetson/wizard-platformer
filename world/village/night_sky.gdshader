shader_type sky;
// A clear night with a full moon where the first light is, stars, and broken clouds lit by the moon.
// Nothing moves, so the sky is only worked out once for reflections.
uniform vec3 top : source_color = vec3(0.045, 0.065, 0.17);
uniform vec3 middle : source_color = vec3(0.13, 0.15, 0.33);
uniform vec3 horizon : source_color = vec3(0.44, 0.32, 0.46);
uniform vec3 moon : source_color = vec3(1.0, 0.95, 0.82);
uniform vec3 cloud_dark : source_color = vec3(0.12, 0.13, 0.27);
uniform vec3 cloud_light : source_color = vec3(0.62, 0.64, 0.80);
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.45;
uniform float moon_size = 0.055;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float billow(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 3.0) * 0.27 + noise(p * 4.3 + 9.0) * 0.15 + noise(p * 8.9) * 0.08;
}

void sky() {
	float up = max(EYEDIR.y, 0.0);
	vec3 color = mix(horizon, middle, smoothstep(0.0, 0.22, up));
	color = mix(color, top, smoothstep(0.18, 0.75, up));

	vec2 dome = vec2(atan(EYEDIR.x, EYEDIR.z) * 60.0 * sqrt(1.0 - up * up), up * 75.0);
	vec2 spot = floor(dome);
	float chance = hash(spot);
	vec2 off = fract(dome) - 0.5 - (vec2(hash(spot + 5.0), hash(spot + 9.0)) - 0.5) * 0.6;
	color += vec3(0.8, 0.85, 1.0) * step(0.955, chance) * smoothstep(0.13, 0.02, length(off)) * smoothstep(0.08, 0.3, up) * (chance - 0.95) * 22.0;

	float toward = LIGHT0_ENABLED ? dot(EYEDIR, LIGHT0_DIRECTION) : -1.0;
	float away = acos(clamp(toward, -1.0, 1.0));
	float disc = smoothstep(moon_size, moon_size * 0.95, away);
	float seas = noise(EYEDIR.xy * 38.0) * 0.6 + noise(EYEDIR.yz * 80.0) * 0.4;
	color = mix(color, moon * (1.75 - 0.75 * smoothstep(0.40, 0.70, seas)), disc);
	color += moon * (0.30 * exp(-away * 9.0) + 0.45 * exp(-max(away - moon_size, 0.0) * 45.0) * (1.0 - disc));

	vec2 p = EYEDIR.xz / (up + 0.16) * 1.25;
	float thick = billow(p);
	float edge = 0.70 - 0.35 * cloud_cover;
	float cloud = smoothstep(edge, edge + 0.17, thick) * smoothstep(0.02, 0.14, up);
	float lit = 0.22 + 1.2 * exp(-away * 2.6);
	// Thin edges glow, thick middles stay dark.
	vec3 cloud_color = mix(cloud_light * lit, cloud_dark, smoothstep(edge + 0.02, edge + 0.26, thick) * 0.85);
	COLOR = mix(color, cloud_color, cloud * 0.90);
}
