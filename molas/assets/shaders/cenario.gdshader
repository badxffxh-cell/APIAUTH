// Cenário com luz principal ASSADA na cor de vértice (Blender) — custo zero no celular.
// Emissão = atlas x luz assada x energia (queda de energia/pisca); ALBEDO pequeno deixa as luzes
// dinâmicas (luz do corredor do jogador) somarem por cima. Sem sombras, sem especular.
shader_type spatial;
render_mode cull_back, specular_disabled, diffuse_lambert;

uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform sampler2D emissao : source_color, filter_nearest, hint_default_black;
uniform float ganho = 1.3;
uniform float energia : hint_range(0.0, 2.0) = 1.0;
uniform float emissao_forca = 1.0;
uniform float recebe_luz : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	vec3 base = texture(atlas, UV).rgb;
	ALBEDO = base * recebe_luz;
	ROUGHNESS = 1.0;
	EMISSION = base * COLOR.rgb * ganho * energia + texture(emissao, UV).rgb * emissao_forca * energia;
}
