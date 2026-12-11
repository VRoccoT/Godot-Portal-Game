shader_type spatial;
render_mode cull_back;

uniform vec4 cor_albedo : source_color = vec4(1.0);
uniform sampler2D textura_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform bool usar_textura = false;
uniform bool usar_projecao_mundo = false;
uniform float escala_textura_mundo : hint_range(0.01, 2.0) = 0.20;
uniform float roughness : hint_range(0.0, 1.0) = 0.8;

// Plano de corte quando a CameraDoPortalA está renderizando (corta atrás do Portal B)
global uniform vec3 corte_a_pos;
global uniform vec3 corte_a_normal;
global uniform vec3 corte_a_cam;   // nível 1 da recursão
global uniform vec3 corte_a_cam2;  // nível 2
global uniform vec3 corte_a_cam3;  // nível 3
global uniform vec3 corte_a_cam4;  // nível 4

// Plano de corte quando a CameraDoPortalB está renderizando (corta atrás do Portal A)
global uniform vec3 corte_b_pos;
global uniform vec3 corte_b_normal;
global uniform vec3 corte_b_cam;
global uniform vec3 corte_b_cam2;
global uniform vec3 corte_b_cam3;
global uniform vec3 corte_b_cam4;

varying vec3 pos_mundo;
varying vec3 normal_mundo;

bool mesma_pos(vec3 a, vec3 b) {
	return distance(a, b) < 0.05;
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 cam = CAMERA_POSITION_WORLD;

	// Quem está renderizando é uma das câmeras da cadeia do Portal A (qualquer nível de recursão)?
	// Todas elas olham para fora do Portal B, então cortam tudo que está atrás do plano do Portal B.
	if (length(corte_a_normal) > 0.1 && (mesma_pos(cam, corte_a_cam) || mesma_pos(cam, corte_a_cam2)
			|| mesma_pos(cam, corte_a_cam3) || mesma_pos(cam, corte_a_cam4))) {
		float dist_a = dot(pos_mundo - corte_a_pos, normalize(corte_a_normal));
		if (dist_a < -0.02) {
			discard;
		}
	}

	// Idem para a cadeia do Portal B (corta atrás do Portal A)
	if (length(corte_b_normal) > 0.1 && (mesma_pos(cam, corte_b_cam) || mesma_pos(cam, corte_b_cam2)
			|| mesma_pos(cam, corte_b_cam3) || mesma_pos(cam, corte_b_cam4))) {
		float dist_b = dot(pos_mundo - corte_b_pos, normalize(corte_b_normal));
		if (dist_b < -0.02) {
			discard;
		}
	}

	vec4 base = cor_albedo;
	if (usar_textura) {
		if (usar_projecao_mundo) {
			vec3 peso = pow(abs(normalize(normal_mundo)), vec3(4.0));
			peso /= max(peso.x + peso.y + peso.z, 0.0001);
			vec3 p = pos_mundo * escala_textura_mundo;
			base *= texture(textura_albedo, p.zy) * peso.x
				+ texture(textura_albedo, p.xz) * peso.y
				+ texture(textura_albedo, p.xy) * peso.z;
		} else {
			base *= texture(textura_albedo, UV);
		}
	}
	ALBEDO = base.rgb;
	ALPHA = base.a;
	ROUGHNESS = roughness;
}
