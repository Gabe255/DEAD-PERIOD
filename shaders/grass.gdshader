shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Grass blades: colour from the mesh (alpha = how high up the blade), sway in the wind,
// shrink away near the edge of the grass radius so they never pop in.
// UV.x = 1 marks the flower (stem + head, UV.y = 1 on the petals): shown only where the clump's
// custom data alpha is 1, petals coloured by the custom data rgb.
uniform float fade_end = 24.0;
uniform float wind = 1.0;

varying float tipv;
varying float petal;
varying vec3 pcol;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float d = length(wp - CAMERA_POSITION_WORLD);
	float shrink = 1.0 - smoothstep(fade_end - 5.0, fade_end, d);
	if (UV.x > 0.5 && INSTANCE_CUSTOM.a < 0.5) {
		shrink = 0.0;
		VERTEX = vec3(0.0);
	}
	VERTEX.y *= shrink;
	float h = COLOR.a;
	float t = TIME * 1.6 + wp.x * 0.35 + wp.z * 0.27;
	VERTEX.x += sin(t) * 0.07 * h * h * wind;
	VERTEX.z += cos(t * 0.8) * 0.05 * h * h * wind;
	tipv = h;
	petal = UV.y;
	pcol = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	ALBEDO = mix(COLOR.rgb, pcol, step(0.5, petal));
	ROUGHNESS = 0.95;
	BACKLIGHT = vec3(0.12, 0.15, 0.05) * tipv;
}
