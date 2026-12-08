shader_type canvas_item;
// Screen edges: a soft vignette always, red when you get hurt or are close to dying, darker and pulsing
// when something is chasing you.
uniform float base = 0.5;
uniform float hurt = 0.0;
uniform float low = 0.0;
uniform float chase = 0.0;
uniform float aspect = 1.777;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0) / vec2(aspect * 0.5 + 0.5, 1.0);
	float r = length(p) * 1.25;
	float edge = smoothstep(0.4, 1.05, r);
	float pulse = 0.75 + 0.25 * sin(TIME * 5.0);
	float red = clamp(hurt + low * pulse, 0.0, 1.0);
	float dark = base * edge + chase * 0.45 * smoothstep(0.35, 1.0, r) * (0.85 + 0.15 * sin(TIME * 7.0));
	float a = clamp(dark + red * 0.9 * smoothstep(0.2, 0.95, r), 0.0, 0.92);
	vec3 c = mix(vec3(0.0, 0.0, 0.02), vec3(0.55, 0.0, 0.02), clamp(red * 1.5, 0.0, 1.0));
	COLOR = vec4(c, a);
}
