// Material PSX para malhas 3D: vértices presos a uma grade de tela,
// mapeamento de textura afim e iluminação por vértice.
shader_type spatial;
render_mode vertex_lighting, cull_back;

uniform sampler2D albedo_texture : source_color, filter_nearest, repeat_enable, hint_default_white;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform vec2 uv_scale = vec2(1.0);
// Linhas verticais da grade de snapping (quanto menor, mais os vértices "tremem").
uniform float snap_resolution = 120.0;
// 0 = textura com perspectiva correta, 1 = totalmente afim (PSX).
uniform float affine_strength : hint_range(0.0, 1.0) = 1.0;

varying vec3 affine_uv;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 grid = vec2(snap_resolution * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, snap_resolution);
	clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	POSITION = clip;

	UV = UV * uv_scale;
	// Interpolar uv*w e w e depois dividir cancela a correção de perspectiva.
	affine_uv = vec3(UV * clip.w, clip.w);
}

void fragment() {
	vec2 uv = mix(UV, affine_uv.xy / affine_uv.z, affine_strength);
	vec4 tex = texture(albedo_texture, uv);
	ALBEDO = tex.rgb * albedo_color.rgb;
}
