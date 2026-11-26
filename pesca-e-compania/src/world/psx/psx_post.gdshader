// Pós-processo PSX em tela cheia: redução de cores com dither ordenado 4x4.
shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
// Níveis por canal (32 = cor de 15 bits do PS1).
uniform float color_levels = 32.0;
uniform float dither_strength : hint_range(0.0, 1.0) = 1.0;

const float BAYER[16] = float[](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0
);

void fragment() {
	vec3 color = texture(screen_texture, SCREEN_UV).rgb;
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	float threshold = BAYER[cell.y * 4 + cell.x] / 16.0 - 0.5;
	float steps = color_levels - 1.0;
	color += threshold * dither_strength / steps;
	color = floor(color * steps + 0.5) / steps;
	COLOR = vec4(clamp(color, 0.0, 1.0), 1.0);
}
