shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
// Puddles: dark water with a fake sky reflection that gets stronger at grazing angles, raindrop
// ripples while it rains, and they swell when the ground is wet.
uniform vec3 sky_col : source_color = vec3(0.6, 0.7, 0.8);
uniform float wet = 0.4;
uniform float rain = 0.0;
varying float seed;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() { seed = INSTANCE_CUSTOM.x; }

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float ang = atan(p.y, p.x);
	float edge = 0.62 + 0.12 * sin(ang * 3.0 + seed * 20.0) + 0.08 * sin(ang * 5.0 + seed * 7.0);
	edge *= 0.55 + 0.45 * wet;
	float r = length(p);
	float m = smoothstep(edge, edge - 0.1, r);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float rip = 0.0;
	if (rain > 0.01) {
		vec2 g = UV * 5.0;
		vec2 c = floor(g);
		vec2 f = fract(g) - 0.5;
		float h = hash(c + seed);
		float t = fract(TIME * 0.8 + h);
		float d = length(f - (vec2(hash(c + 1.3), hash(c + 7.1)) - 0.5) * 0.4);
		rip = sin((d - t * 0.45) * 70.0) * smoothstep(0.08, 0.0, abs(d - t * 0.45)) * (1.0 - t) * rain;
	}
	ALBEDO = vec3(0.025, 0.03, 0.035);
	ROUGHNESS = 0.03;
	SPECULAR = 1.0;
	EMISSION = sky_col * (0.12 + 0.55 * fr) * (1.0 + rip * 0.8);
	ALPHA = m * (0.5 + 0.4 * wet);
}
