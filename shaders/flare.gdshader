shader_type canvas_item;
render_mode blend_add;
// Lens flare: a soft starburst on the sun and a line of coloured ghosts through the middle of the screen.
uniform vec2 sun_uv = vec2(0.5, 0.3);
uniform float strength = 0.0;
uniform float aspect = 1.777;

float ghost(vec2 uv, vec2 at, float r, float soft) {
	vec2 d = (uv - at) * vec2(aspect, 1.0);
	return smoothstep(r, r * soft, length(d));
}

void fragment() {
	vec2 uv = UV;
	vec2 d = (uv - sun_uv) * vec2(aspect, 1.0);
	float r = length(d);
	float a = atan(d.y, d.x);
	float star = exp(-r * 9.0) * (0.6 + 0.4 * pow(abs(cos(a * 3.0)), 30.0)) + exp(-r * 30.0) * 0.6;
	vec2 axis = vec2(0.5) - sun_uv;
	vec3 col = vec3(1.0, 0.9, 0.75) * star;
	col += vec3(0.35, 0.6, 1.0) * ghost(uv, sun_uv + axis * 0.7, 0.05, 0.6) * 0.18;
	col += vec3(1.0, 0.55, 0.3) * ghost(uv, sun_uv + axis * 1.2, 0.08, 0.85) * 0.12;
	col += vec3(0.5, 1.0, 0.6) * ghost(uv, sun_uv + axis * 1.55, 0.03, 0.3) * 0.2;
	col += vec3(0.8, 0.5, 1.0) * ghost(uv, sun_uv + axis * 2.0, 0.13, 0.9) * 0.08;
	COLOR = vec4(col * strength, 1.0);
}
