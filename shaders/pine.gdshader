shader_type spatial;
render_mode cull_back, specular_disabled;
// Pine crowns: world-space needle texture tinted by the instance colour, swaying in the wind
// (the top of each tier moves most; storms push harder).
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float scale = 0.55;
uniform float wind = 1.0;
varying vec3 wpos;
varying vec3 wn;

void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float t = TIME * (1.1 + wind * 0.4) + o.x * 0.21 + o.z * 0.17;
	float h = clamp(VERTEX.y + 0.72, 0.0, 1.6);
	VERTEX.x += (sin(t) * 0.035 + sin(t * 2.7) * 0.01) * h * wind;
	VERTEX.z += cos(t * 0.77) * 0.03 * h * wind;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 b = pow(abs(wn), vec3(4.0));
	b /= (b.x + b.y + b.z);
	vec3 p = wpos * scale;
	vec3 tx = texture(tex, p.zy).rgb * b.x + texture(tex, p.xz).rgb * b.y + texture(tex, p.xy).rgb * b.z;
	ALBEDO = COLOR.rgb * tx;
	ROUGHNESS = 0.9;
}
