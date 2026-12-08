shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled;
// Flat wear marks laid on roads and floors: one atlas of 4x2 cells, the cell and opacity come per instance.
uniform sampler2D atlas : source_color, filter_linear_mipmap;
varying vec2 cellv;
varying float alphav;

void vertex() {
	float c = floor(INSTANCE_CUSTOM.x * 8.0 + 0.5);
	cellv = vec2(mod(c, 4.0), floor(c / 4.0));
	alphav = INSTANCE_CUSTOM.y;
}

void fragment() {
	vec4 t = texture(atlas, (cellv + UV) / vec2(4.0, 2.0));
	ALBEDO = t.rgb;
	ALPHA = t.a * alphav;
	ROUGHNESS = 0.9;
}
