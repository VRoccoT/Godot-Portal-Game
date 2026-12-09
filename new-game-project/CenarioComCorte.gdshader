shader_type spatial;
render_mode cull_back;

uniform vec4 cor_albedo : source_color = vec4(1.0);
uniform sampler2D textura_albedo : source_color, filter_linear_mipmap;
uniform bool usar_textura = false;
uniform float roughness : hint_range(0.0, 1.0) = 0.8;

// Plano de corte quando a CameraDoPortalA está renderizando (corta atrás do Portal B)
global uniform vec3 corte_a_pos;
global uniform vec3 corte_a_normal;
global uniform vec3 corte_a_cam;

// Plano de corte quando a CameraDoPortalB está renderizando (corta atrás do Portal A)
global uniform vec3 corte_b_pos;
global uniform vec3 corte_b_normal;
global uniform vec3 corte_b_cam;

varying vec3 pos_mundo;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Verifica se quem está renderizando agora é a CameraDoPortalA
	if (length(corte_a_normal) > 0.1 && distance(CAMERA_POSITION_WORLD, corte_a_cam) < 0.05) {
		float dist_a = dot(pos_mundo - corte_a_pos, normalize(corte_a_normal));
		if (dist_a < -0.02) {
			discard;
		}
	}

	// Verifica se quem está renderizando agora é a CameraDoPortalB
	if (length(corte_b_normal) > 0.1 && distance(CAMERA_POSITION_WORLD, corte_b_cam) < 0.05) {
		float dist_b = dot(pos_mundo - corte_b_pos, normalize(corte_b_normal));
		if (dist_b < -0.02) {
			discard;
		}
	}

	vec4 base = cor_albedo;
	if (usar_textura) {
		base *= texture(textura_albedo, UV);
	}
	ALBEDO = base.rgb;
	ROUGHNESS = roughness;
}