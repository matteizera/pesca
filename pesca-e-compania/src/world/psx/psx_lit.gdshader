// Material PSX para malhas 3D: vértices presos a uma grade de tela,
// mapeamento de textura afim e iluminação por vértice.
shader_type spatial;
render_mode vertex_lighting, cull_back;

uniform sampler2D albedo_texture : source_color, filter_nearest_mipmap, repeat_enable, hint_default_white;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform vec2 uv_scale = vec2(1.0);
uniform bool ground_tint = false;
// Linhas da grade de snapping. Zero desativa a quantização da posição.
uniform float snap_resolution = 120.0;
// 0 = textura com perspectiva correta, 1 = totalmente afim (PSX).
uniform float affine_strength : hint_range(0.0, 1.0) = 1.0;

varying vec3 affine_uv;
varying vec3 vertex_tint;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (snap_resolution > 0.0) {
		vec2 grid = vec2(snap_resolution * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, snap_resolution);
		clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	}
	POSITION = clip;

	UV = UV * uv_scale;
	// Interpolar uv*w e w e depois dividir cancela a correção de perspectiva.
	affine_uv = vec3(UV * clip.w, clip.w);
	vertex_tint = COLOR.rgb;
}

void fragment() {
	vec2 uv = UV;
	if (affine_strength > 0.0) {
		uv = mix(UV, affine_uv.xy / affine_uv.z, affine_strength);
	}
	vec4 tex;
	if (snap_resolution <= 0.0 && affine_strength <= 0.0) {
		// Mipmaps reduzem a cintilação em ângulos rasantes nas superfícies estáveis.
		tex = texture(albedo_texture, uv);
	} else {
		tex = textureLod(albedo_texture, uv, 0.0);
	}
	ALBEDO = tex.rgb * albedo_color.rgb;
	if (ground_tint) {
		vec2 tile = floor(uv * 14.0);
		float speckle = fract(52.9829189 * fract(dot(tile, vec2(0.06711056, 0.00583715))));
		ALBEDO *= vertex_tint * mix(0.83, 1.13, speckle);
	}
}
