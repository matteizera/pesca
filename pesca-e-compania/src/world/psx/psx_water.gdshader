// Água PSX: ondas por vértice, vértices presos à grade de tela, cor por altura.
shader_type spatial;
render_mode vertex_lighting, cull_disabled;

uniform vec4 deep_color : source_color = vec4(0.06, 0.1, 0.12, 1.0);
uniform vec4 crest_color : source_color = vec4(0.18, 0.24, 0.26, 1.0);
uniform float wave_height = 0.15;
uniform float wave_length = 6.0;
uniform float wave_speed = 0.6;
uniform float snap_resolution = 120.0;

varying float crest;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = 6.2831 / wave_length;
	float t = TIME * wave_speed;
	float wave = sin(world.x * k + t) * 0.6 + sin(world.z * k * 0.7 - t * 1.3) * 0.4;
	VERTEX.y += wave * wave_height;
	crest = wave * 0.5 + 0.5;

	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 grid = vec2(snap_resolution * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, snap_resolution);
	clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	POSITION = clip;
}

void fragment() {
	ALBEDO = mix(deep_color.rgb, crest_color.rgb, crest);
	ROUGHNESS = 0.4;
}
