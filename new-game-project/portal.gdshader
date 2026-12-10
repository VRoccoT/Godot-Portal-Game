shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, ambient_light_disabled;

uniform sampler2D portal_texture : filter_linear;
uniform bool portal_ativo = false;
uniform vec3 cor_fechado : source_color = vec3(0.35, 0.35, 0.35);
uniform float correcao_contraste : hint_range(2.0, 3.0) = 2.55;
// Usado pelas telas dos níveis internos da recursão (desenhadas dentro de um SubViewport
// com exposição própria): divide pela exposição para a cor passar idêntica de nível a nível.
uniform float divisor_exposicao : hint_range(0.1, 4.0) = 1.0;

// Novos parâmetros para a borda colorida de cada portal
uniform vec3 cor_borda : source_color = vec3(0.0, 0.65, 1.0); // Azul padrão
uniform float largura_borda : hint_range(0.01, 0.25) = 0.06;

vec3 srgb_para_linear(vec3 c) {
	return mix(
		c / 12.92,
		pow((c + 0.055) / 1.055, vec3(correcao_contraste)),
		step(vec3(0.04045), c)
	);
}

void fragment() {
	// UV vai de 0.0 a 1.0 nas bordas do retângulo TelaPortal.
	// Compensa a proporção 2.0 x 3.5 (1 : 1.75) para que a espessura da borda fique igual nos 4 lados
	float borda_x = largura_borda;
	float borda_y = largura_borda * (2.0 / 3.5);
	
	bool na_borda = UV.x < borda_x || UV.x > (1.0 - borda_x) || UV.y < borda_y || UV.y > (1.0 - borda_y);

	if (na_borda) {
		ALBEDO = cor_borda;
	} else if (portal_ativo) {
		vec3 cor_srgb = texture(portal_texture, SCREEN_UV).rgb;
		ALBEDO = srgb_para_linear(cor_srgb) / divisor_exposicao;
	} else {
		ALBEDO = cor_fechado;
	}
}