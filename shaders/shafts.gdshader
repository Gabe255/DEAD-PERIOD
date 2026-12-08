shader_type canvas_item;
render_mode blend_add;
// Soft light shafts fanning out from a low sun (morning / dusk), drawn over the screen.
uniform vec2 sun_uv = vec2(0.5, 0.3);
uniform float strength = 0.0;
uniform vec3 col : source_color = vec3(1.0, 0.8, 0.5);
uniform float aspect = 1.777;

float hash(float n) { return fract(sin(n) * 43758.5453); }
float n1(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(hash(i), hash(i + 1.0), f); }

void fragment() {
	vec2 dv = UV - sun_uv;
	dv.x *= aspect;
	float r = length(dv);
	float a = atan(dv.y, dv.x);
	float rays = n1(a * 9.0 + TIME * 0.08) * 0.6 + n1(a * 23.0 - TIME * 0.05) * 0.4;
	rays = smoothstep(0.35, 1.0, rays);
	float glow = exp(-r * 3.2);
	float v = (rays * exp(-r * 1.6) * 0.7 + glow * 0.5) * strength;
	COLOR = vec4(col * v, 1.0);
}
