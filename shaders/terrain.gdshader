shader_type spatial;
// The ground: grass texture at two sizes (so the repeat doesn't show), fading to rock on steep slopes,
// tinted by the smooth per-point colours (moss, dirt patches, road shoulders).
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wpos;
varying vec3 wn;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

void fragment() {
	vec3 g1 = texture(grass_tex, wpos.xz * 0.4).rgb;
	vec3 g2 = texture(grass_tex, wpos.xz * 0.093 + vec2(0.37, 0.11)).rgb;
	vec3 g = g1 * 0.6 + g2 * 0.4;
	float slope = 1.0 - normalize(wn).y;
	vec3 r = texture(rock_tex, vec2(wpos.x + wpos.z, wpos.y) * 0.25).rgb;
	vec3 t = mix(g, r, smoothstep(0.18, 0.4, slope));
	ALBEDO = COLOR.rgb * t;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
