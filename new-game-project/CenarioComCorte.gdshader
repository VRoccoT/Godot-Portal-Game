shader_type spatial;
render_mode cull_back;

uniform vec4 cor_albedo : source_color = vec4(1.0);
uniform sampler2D textura_albedo : source_color, filter_linear_mipmap;
uniform bool usar_textura = false;
uniform float roughness : hint_range(0.0, 1.0) = 0.8;

// Plano de corte para a cadeia de câmeras do Portal A (corta atrás do Portal B)
global uniform vec3 corte_a_pos;
global uniform vec3 corte_a_normal;
global uniform vec3 corte_a_cam;
global uniform vec3 corte_a_cam2;
global uniform vec3 corte_a_cam3;
global uniform vec3 corte_a_cam4;

// Plano de corte para a cadeia de câmeras do Portal B (corta atrás do Portal A)
global uniform vec3 corte_b_pos;
global uniform vec3 corte_b_normal;
global uniform vec3 corte_b_cam;
global uniform vec3 corte_b_cam2;
global uniform vec3 corte_b_cam3;
global uniform vec3 corte_b_cam4;

varying vec3 pos_mundo;

bool mesma_pos(vec3 a, vec3 b) {
	vec3 d = a - b;
	return dot(d, d) < 0.0025; // equivale a distance(a, b) < 0.05 sem sqrt
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 cam = CAMERA_POSITION_WORLD;

	// Cadeia do Portal A (níveis 1 a 4): descarta geometria atrás do Portal B
	if (dot(corte_a_normal, corte_a_normal) > 0.01 && (
			mesma_pos(cam, corte_a_cam) || mesma_pos(cam, corte_a_cam2) ||
			mesma_pos(cam, corte_a_cam3) || mesma_pos(cam, corte_a_cam4))) {
		if (dot(pos_mundo - corte_a_pos, normalize(corte_a_normal)) < -0.02) {
			discard;
		}
	}

	// Cadeia do Portal B (níveis 1 a 4): descarta geometria atrás do Portal A
	if (dot(corte_b_normal, corte_b_normal) > 0.01 && (
			mesma_pos(cam, corte_b_cam) || mesma_pos(cam, corte_b_cam2) ||
			mesma_pos(cam, corte_b_cam3) || mesma_pos(cam, corte_b_cam4))) {
		if (dot(pos_mundo - corte_b_pos, normalize(corte_b_normal)) < -0.02) {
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