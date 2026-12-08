shader_type canvas_item;
// Aiming down sights: the edges of the screen go soft so your eye goes to the middle.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float amount = 0.0;
uniform float aspect = 1.777;

void fragment() {
	vec2 p = (SCREEN_UV - 0.5) * vec2(aspect, 1.0);
	float m = smoothstep(0.35, 0.95, length(p)) * amount;
	vec2 px = SCREEN_PIXEL_SIZE * 3.5 * m;
	vec3 c = texture(screen_tex, SCREEN_UV).rgb * 0.2;
	c += texture(screen_tex, SCREEN_UV + vec2(px.x, 0.0)).rgb * 0.1;
	c += texture(screen_tex, SCREEN_UV - vec2(px.x, 0.0)).rgb * 0.1;
	c += texture(screen_tex, SCREEN_UV + vec2(0.0, px.y)).rgb * 0.1;
	c += texture(screen_tex, SCREEN_UV - vec2(0.0, px.y)).rgb * 0.1;
	c += texture(screen_tex, SCREEN_UV + px * 1.6).rgb * 0.1;
	c += texture(screen_tex, SCREEN_UV - px * 1.6).rgb * 0.1;
	c += texture(screen_tex, SCREEN_UV + vec2(px.x, -px.y) * 1.6).rgb * 0.1;
	c += texture(screen_tex, SCREEN_UV + vec2(-px.x, px.y) * 1.6).rgb * 0.1;
	COLOR = vec4(c, 1.0);
}
