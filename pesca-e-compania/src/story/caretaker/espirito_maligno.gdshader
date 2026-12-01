shader_type spatial;
render_mode unshaded, cull_back, depth_prepass_alpha;

uniform vec4 eye_color : source_color = vec4(1.0, 0.035, 0.025, 1.0);
uniform float foot_opacity : hint_range(0.0, 1.0) = 0.52;
uniform float foot_fade_height : hint_range(0.02, 0.4) = 0.19;

instance uniform float fade : hint_range(0.0, 1.0) = 1.0;

varying vec3 model_position;

void vertex() {
	model_position = VERTEX;
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 grid = vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0) * 120.0;
	clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	POSITION = clip;
}

void fragment() {
	// Os olhos seguem a malha do rosto, nos dois lados do centro da cabeça.
	float eye_x = abs(model_position.x + 0.047) - 0.042;
	float eye_y = model_position.y - 1.653 - eye_x * 0.27;
	vec2 eye = abs(vec2(eye_x, eye_y)) / vec2(0.026, 0.014);
	bool on_eye = model_position.z > 0.046 && eye.x < 1.0 && eye.y + 0.68 * eye.x < 1.0;
	ALBEDO = on_eye ? eye_color.rgb : vec3(0.0);
	ALPHA = mix(foot_opacity, 1.0, smoothstep(0.0, foot_fade_height, model_position.y)) * fade;
}
