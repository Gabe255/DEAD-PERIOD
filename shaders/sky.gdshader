shader_type sky;
// Hollowbrook's sky: a gradient with a warm glow around a low sun, a sun disc by day and a moon by night,
// stars that come out after dusk, drifting clouds that thicken with the weather, and lightning flashes.
uniform vec3 top_col : source_color = vec3(0.29, 0.47, 0.69);
uniform vec3 hor_col : source_color = vec3(0.81, 0.88, 0.92);
uniform vec3 ground_col : source_color = vec3(0.16, 0.15, 0.13);
uniform vec3 sun_dir = vec3(0.0, 0.5, 0.8);
uniform vec3 sun_col : source_color = vec3(1.0, 0.94, 0.85);
uniform float night = 0.0;
uniform float dusk = 0.0;
uniform float cover = 0.3;
uniform float flash = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float hash3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; }
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float y = d.y;
	vec3 col = mix(hor_col, top_col, pow(clamp(y, 0.0, 1.0), 0.55));
	float sd = max(dot(d, normalize(sun_dir)), 0.0);
	// warm glow around a low sun (sunset / sunrise), strongest near the horizon
	col += sun_col * pow(sd, 5.0) * dusk * 0.75 * (1.0 - clamp(y * 1.6, 0.0, 1.0));
	col += sun_col * pow(sd, 60.0) * 0.35 * (1.0 - night);
	if (!AT_CUBEMAP_PASS && y > -0.02) {
		// stars (hashed cells on the sky sphere), twinkling a little
		if (night > 0.01) {
			vec3 c = floor(d * 160.0);
			float h = hash3(c);
			float st = step(0.9972, h) * (1.0 - smoothstep(0.08, 0.45, length(fract(d * 160.0) - 0.5)));
			st *= 0.6 + 0.4 * sin(TIME * (2.0 + h * 6.0) + h * 40.0);
			col += vec3(0.9, 0.92, 1.0) * st * night * smoothstep(0.0, 0.25, y) * (1.0 - cover);
		}
		// the sun by day, the moon by night (the same light swings round)
		float disc = smoothstep(0.9993, 0.9996, sd);
		vec3 moon = vec3(0.88, 0.9, 0.95) * (0.85 + 0.15 * noise(d.xz * 300.0));
		col = mix(col, mix(vec3(1.0, 0.97, 0.9) * 3.0, moon * 1.4, night), disc * (1.0 - cover * 0.8));
		col += vec3(0.6, 0.65, 0.8) * pow(sd, 400.0) * night * 0.5;
		// clouds on a flat layer, drifting with the wind
		float yy = max(y, 0.03);
		vec2 uv = d.xz / yy * 0.55 + vec2(TIME * 0.006, TIME * 0.0025);
		float n = fbm(uv * 1.4);
		float dens = smoothstep(0.78 - cover * 0.5, 1.0 - cover * 0.45, n) * smoothstep(0.0, 0.18, y);
		float shade = fbm(uv * 1.4 + normalize(sun_dir).xz * 0.15);
		vec3 lit = mix(vec3(1.0), sun_col, 0.5 + dusk * 0.4) * mix(1.0, 0.25, night);
		vec3 dark = mix(hor_col * 0.7, vec3(0.35, 0.37, 0.42), cover) * mix(1.0, 0.35, night);
		vec3 cc = mix(lit, dark, clamp(shade * 0.9 + cover * 0.5, 0.0, 1.0));
		cc += sun_col * pow(sd, 8.0) * dusk * 0.6 * (1.0 - night);
		col = mix(col, cc, dens * 0.92);
		col += vec3(0.65, 0.7, 0.9) * flash * (0.25 + dens * 0.9);
	}
	col = mix(col, ground_col, smoothstep(0.0, -0.1, y));
	COLOR = col;
}
