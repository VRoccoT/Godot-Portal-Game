extends Node3D

@export var outro_portal: Node3D
@export var cor_da_borda: Color = Color(0.0, 0.65, 1.0)
@export var id_portal: String = "A"
## Quantos níveis de recursão renderizar (portal dentro de portal). Cada nível custa um SubViewport extra.
@export_range(1, 4) var profundidade_recursao: int = 3

@onready var tela_portal: MeshInstance3D = $TelaPortal
@onready var sub_viewport: SubViewport = $SubViewport
@onready var minha_camera: Camera3D = $SubViewport/CameraDoPortal
@onready var area_travessia: Area3D = $AreaTravessia

var camera_do_jogador: Camera3D
var material_portal: ShaderMaterial
var superficie: StaticBody3D = null

# --- Recursão -------------------------------------------------------------
# Camadas de visibilidade (bits 10 a 17) reservadas para as telas dos portais.
# Cada nível de cada portal tem a sua própria camada: a câmera do nível N só enxerga
# a tela do nível N+1, que mostra a textura renderizada pela câmera do nível N+1.
const MAX_NIVEIS: int = 4
const PRIMEIRO_BIT_PORTAL: int = 10
const ESCALA_RESOLUCAO: Array[float] = [0.75, 0.5, 0.35, 0.25]
const MASCARA_IDENTIFICACAO: int = 3 << 18
const MASCARA_CENARIO: int = 0x3FF # bits 0..9: cenário, jogador (bit 1), blocos...
const LONGE: Vector3 = Vector3(1.0e9, 1.0e9, 1.0e9)

var cadeia: int = 0 # 0 = portal A, 1 = portal B
var niveis: Array[Dictionary] = [] # { viewport, camera, malha, material }
var mascara_minhas_camadas: int = 0

var corpos_na_area: Dictionary = {}

func _bit_camada(nivel: int) -> int:
	# nivel começa em 1
	return 1 << (PRIMEIRO_BIT_PORTAL + (nivel - 1) * 2 + cadeia)

func _ready() -> void:
	process_priority = 100
	cadeia = 0 if id_portal.strip_edges().to_upper() == "A" else 1
	profundidade_recursao = clampi(profundidade_recursao, 1, MAX_NIVEIS)

	var mat_base: ShaderMaterial = null
	if tela_portal.material_override is ShaderMaterial:
		mat_base = tela_portal.material_override
	elif tela_portal.material_overlay is ShaderMaterial:
		mat_base = tela_portal.material_overlay
	else:
		mat_base = tela_portal.get_active_material(0) as ShaderMaterial

	# Nível 1: nós que já existem na cena (TelaPortal / SubViewport / CameraDoPortal)
	for k in range(1, profundidade_recursao + 1):
		mascara_minhas_camadas |= _bit_camada(k)

	var nivel1: Dictionary = {
		"viewport": sub_viewport,
		"camera": minha_camera,
		"malha": tela_portal,
		"material": null,
	}
	niveis.append(nivel1)

	# Níveis 2..N: criados por código, copiando os do nível 1
	for k in range(2, profundidade_recursao + 1):
		var vp := SubViewport.new()
		vp.name = "SubViewportNivel%d" % k
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.msaa_3d = sub_viewport.msaa_3d
		add_child(vp)

		var cam := Camera3D.new()
		cam.name = "CameraNivel%d" % k
		cam.environment = minha_camera.environment
		vp.add_child(cam)

		var malha := MeshInstance3D.new()
		malha.name = "TelaPortalNivel%d" % k
		malha.mesh = tela_portal.mesh
		malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		malha.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(malha)

		niveis.append({ "viewport": vp, "camera": cam, "malha": malha, "material": null })

	# Materiais: cada tela amostra a textura do SEU nível
	for i in niveis.size():
		var n: Dictionary = niveis[i]
		var nivel: int = i + 1
		var malha: MeshInstance3D = n["malha"]
		malha.layers = _bit_camada(nivel)
		if mat_base:
			var mat: ShaderMaterial = mat_base.duplicate() as ShaderMaterial
			mat.set_shader_parameter("cor_borda", cor_da_borda)
			mat.set_shader_parameter("portal_texture", (n["viewport"] as SubViewport).get_texture())
			# Todos os níveis usam a mesma conversão sRGB -> linear.
			mat.set_shader_parameter("correcao_contraste", 2.4)
			mat.set_shader_parameter("divisor_exposicao", 1.0)
			malha.material_override = mat
			n["material"] = mat
	material_portal = niveis[0]["material"]

	_ajustar_tamanhos()
	get_viewport().size_changed.connect(_ajustar_tamanhos)

func _ajustar_tamanhos() -> void:
	var base: Vector2i = get_viewport().size
	for i in niveis.size():
		var esc: float = ESCALA_RESOLUCAO[mini(i, ESCALA_RESOLUCAO.size() - 1)]
		(niveis[i]["viewport"] as SubViewport).size = Vector2i(
			maxi(16, int(base.x * esc)), maxi(16, int(base.y * esc)))

# Somente os RigidBody3D são controlados por estas exceções.
# O CharacterBody3D é controlado exclusivamente por jogador.gd.
func liberar_excecao_bloco(bloco: RigidBody3D) -> void:
	if not is_instance_valid(bloco):
		return
	var parede: Object = corpos_na_area.get(bloco, null)
	if is_instance_valid(parede):
		bloco.remove_collision_exception_with(parede)
		bloco.sleeping = false
	corpos_na_area.erase(bloco)


func liberar_todas_excecoes() -> void:
	for body in corpos_na_area.keys():
		if is_instance_valid(body):
			liberar_excecao_bloco(body)
	corpos_na_area.clear()


# Guarda o corpo concreto e um número de geração: um timer antigo não
# deve remover o bloqueio de uma travessia posterior ou de outro bloco.
func marcar_bloco_teletransportado(bloco: RigidBody3D, duracao: float) -> void:
	var geracao: int = int(bloco.get_meta("geracao_portal", 0)) + 1
	bloco.set_meta("geracao_portal", geracao)
	bloco.set_meta("recem_teletransportado_portal", true)
	get_tree().create_timer(duracao).timeout.connect(func():
		if is_instance_valid(bloco) and int(bloco.get_meta("geracao_portal", 0)) == geracao:
			bloco.set_meta("recem_teletransportado_portal", false)
	)


# Usa a iluminacao efetiva da cena sem repetir o tone mapping da camera principal.
func _configurar_ambiente_portais() -> void:
	var ambiente_base: Environment = camera_do_jogador.environment
	if ambiente_base == null:
		ambiente_base = camera_do_jogador.get_world_3d().environment
	if ambiente_base == null:
		ambiente_base = camera_do_jogador.get_world_3d().fallback_environment
	if ambiente_base == null:
		ambiente_base = minha_camera.environment
	if ambiente_base == null:
		return

	# Duplica o recurso: o ambiente da camera principal permanece intacto.
	var ambiente_virtual: Environment = ambiente_base.duplicate() as Environment
	ambiente_virtual.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	ambiente_virtual.tonemap_exposure = 1.0
	# O viewport final aplica o tone mapping e os ajustes de cor.
	ambiente_virtual.adjustment_enabled = false
	for n in niveis:
		var cam: Camera3D = n["camera"]
		cam.environment = ambiente_virtual


func _process(_delta: float) -> void:
	if not is_instance_valid(camera_do_jogador):
		camera_do_jogador = get_viewport().get_camera_3d()
		if not camera_do_jogador:
			return
		_configurar_ambiente_portais()

	# A câmera do jogador vê o cenário + só a tela de nível 1 deste portal
	# (as telas dos níveis internos pertencem às câmeras dos SubViewports).
	camera_do_jogador.cull_mask = (camera_do_jogador.cull_mask & ~(mascara_minhas_camadas | MASCARA_IDENTIFICACAO)) | _bit_camada(1)

	var par_completo: bool = visible and outro_portal != null and outro_portal.visible

	for n in niveis:
		var mat: ShaderMaterial = n["material"]
		if mat:
			mat.set_shader_parameter("portal_ativo", par_completo)

	if not par_completo:
		var prefixo: String = "corte_a_" if cadeia == 0 else "corte_b_"
		RenderingServer.global_shader_parameter_set(prefixo + "normal", Vector3.ZERO)
		for k in range(1, MAX_NIVEIS + 1):
			var nome: String = prefixo + ("cam" if k == 1 else "cam%d" % k)
			RenderingServer.global_shader_parameter_set(nome, LONGE)
		for n in niveis:
			(n["viewport"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
		return

	_atualizar_perspectiva_portal()

# Leva um transform do lado deste portal para o lado do outro portal (atravessar o portal).
func _mapear_para_saida(t: Transform3D) -> Transform3D:
	var local_t: Transform3D = global_transform.affine_inverse() * t
	return outro_portal.global_transform * (Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * local_t)

# O portal (esfera envolvente) aparece de frente para esta câmera e dentro do seu campo de visão?
func _portal_visivel_pela_camera(cam: Camera3D) -> bool:
	var normal_este: Vector3 = global_transform.basis.z.normalized()
	if (cam.global_position - global_position).dot(normal_este) <= 0.0:
		return false # a câmera está atrás do portal: a face da tela é descartada (cull_back)
	var raio: float = 2.1 # meia-diagonal de 2.0 x 3.5 = ~2.02
	var ref: Vector3 = cam.global_position - cam.global_transform.basis.z * (cam.near + 1.0)
	for plano: Plane in cam.get_frustum():
		var d_centro: float = plano.distance_to(global_position)
		var d_ref: float = plano.distance_to(ref)
		if signf(d_centro) != signf(d_ref) and absf(d_centro) > raio:
			return false
	return true

func _atualizar_perspectiva_portal() -> void:
	var prefixo: String = "corte_a_" if cadeia == 0 else "corte_b_"
	var normal_saida: Vector3 = outro_portal.global_transform.basis.z.normalized()
	# O plano de corte é sempre o do portal de saída, em todos os níveis da cadeia
	RenderingServer.global_shader_parameter_set(prefixo + "pos", outro_portal.global_position)
	RenderingServer.global_shader_parameter_set(prefixo + "normal", normal_saida)

	var cantos_locais := [
		Vector3(-1.0, -1.75, 0.0),
		Vector3( 1.0, -1.75, 0.0),
		Vector3(-1.0,  1.75, 0.0),
		Vector3( 1.0,  1.75, 0.0)
	]

	var transform_anterior: Transform3D = camera_do_jogador.global_transform
	var camera_anterior: Camera3D = camera_do_jogador
	var cadeia_visivel: bool = camera_do_jogador.global_position.distance_to(global_position) < 3.0 or _portal_visivel_pela_camera(camera_do_jogador)

	for i in niveis.size():
		var n: Dictionary = niveis[i]
		var vp: SubViewport = n["viewport"]
		var cam: Camera3D = n["camera"]
		var nome_global: String = prefixo + ("cam" if i == 0 else "cam%d" % (i + 1))

		# Nível 1 sempre renderiza. Os seguintes só se a câmera anterior enxerga este portal.
		var ativo: bool = cadeia_visivel and (i == 0 or _portal_visivel_pela_camera(camera_anterior))
		cadeia_visivel = ativo
		if not ativo:
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			RenderingServer.global_shader_parameter_set(nome_global, LONGE)
			continue

		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS

		cam.global_transform = _mapear_para_saida(transform_anterior)
		cam.fov = camera_do_jogador.fov
		cam.far = camera_do_jogador.far
		# Esta câmera enxerga o cenário + SOMENTE a tela do próximo nível
		var mascara: int = MASCARA_CENARIO | (1 << (18 + cadeia))
		if i + 1 < niveis.size():
			mascara |= _bit_camada(i + 2)
		cam.cull_mask = mascara

		# Plano near logo antes do portal de saída (evita ver a parede atrás dele)
		var normal_cam: Vector3 = -cam.global_transform.basis.z.normalized()
		var menor_distancia: float = INF
		for canto in cantos_locais:
			var pos_global_canto: Vector3 = outro_portal.to_global(canto)
			var dist: float = (pos_global_canto - cam.global_position).dot(normal_cam)
			if dist < menor_distancia:
				menor_distancia = dist
		cam.near = max(0.05, menor_distancia - 0.1)

		RenderingServer.global_shader_parameter_set(nome_global, cam.global_position)

		transform_anterior = cam.global_transform
		camera_anterior = cam

# A Area3D é usada exclusivamente para os blocos.
func _physics_process(_delta: float) -> void:
	if not visible or not outro_portal or not outro_portal.visible or not is_instance_valid(superficie):
		liberar_todas_excecoes()
		return

	var corpos_atuais := area_travessia.get_overlapping_bodies()
	for body in corpos_atuais:
		if not body is RigidBody3D:
			continue
		if body.get_meta("recem_teletransportado_portal", false):
			liberar_excecao_bloco(body)
			continue
		var pos_bloco_local: Vector3 = to_local(body.global_position)
		var bloco_na_moldura: bool = absf(pos_bloco_local.x) < 1.05 and absf(pos_bloco_local.y) < 1.80 and pos_bloco_local.z > -0.6
		if bloco_na_moldura:
			if corpos_na_area.get(body, null) == null:
				body.add_collision_exception_with(superficie)
				corpos_na_area[body] = superficie
				body.sleeping = false
			if not body.get_meta("sendo_segurado", false) and pos_bloco_local.z <= 0.15:
				_teletransportar_rigidbody(body)
		else:
			liberar_excecao_bloco(body)

	for body in corpos_na_area.keys():
		if not is_instance_valid(body):
			corpos_na_area.erase(body)
		elif not (body in corpos_atuais):
			liberar_excecao_bloco(body)


func _on_area_travessia_body_entered(_body: Node3D) -> void:
	pass


func _on_area_travessia_body_exited(body: Node3D) -> void:
	if body is RigidBody3D:
		liberar_excecao_bloco(body)


# Compensa apenas a elevacao artificial do centro do corpo em pares de piso.
# A diferenca REAL de altura entre os dois portais nao e descontada.
# Conserva as componentes tangenciais e a direcao vertical de saida.
func _compensar_elevacao_piso(v: Vector3, altura_entrada: float, altura_saida: float, gravidade: float) -> Vector3:
	if global_transform.basis.z.normalized().y < 0.99:
		return v
	if outro_portal.global_transform.basis.z.normalized().y < 0.99:
		return v
	var entrada_relativa: float = altura_entrada - global_position.y
	var saida_relativa: float = altura_saida - outro_portal.global_position.y
	var elevacao: float = maxf(0.0, saida_relativa - entrada_relativa)
	# Energia por unidade de massa: v_y^2/2 + g*h.
	# Se nao houver energia suficiente para a folga, sai sem impulso vertical.
	v.y = signf(v.y) * sqrt(maxf(0.0, v.y * v.y - 2.0 * gravidade * elevacao))
	return v


func _teletransportar_rigidbody(bloco: RigidBody3D) -> void:
	var altura_entrada: float = bloco.global_position.y
	var gravidade: float = maxf(0.0, float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)) * bloco.gravity_scale)
	marcar_bloco_teletransportado(bloco, 0.15)
	liberar_excecao_bloco(bloco)
	outro_portal.liberar_excecao_bloco(bloco)
	bloco.sleeping = false

	var local_transform: Transform3D = global_transform.affine_inverse() * bloco.global_transform
	local_transform.origin.z = 0.0
	var transform_saida: Transform3D = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * local_transform
	var nova_transform: Transform3D = outro_portal.global_transform * transform_saida

	var normal_saida: Vector3 = outro_portal.global_transform.basis.z.normalized()
	bloco.global_transform = nova_transform
	bloco.global_position += normal_saida * 0.65

	var vel_local: Vector3 = global_transform.basis.inverse() * bloco.linear_velocity
	vel_local = vel_local.rotated(Vector3.UP, PI)
	var v_saida: Vector3 = outro_portal.global_transform.basis * vel_local
	bloco.linear_velocity = _compensar_elevacao_piso(v_saida, altura_entrada, bloco.global_position.y, gravidade)

	var ang_local: Vector3 = global_transform.basis.inverse() * bloco.angular_velocity
	ang_local = ang_local.rotated(Vector3.UP, PI)
	bloco.angular_velocity = outro_portal.global_transform.basis * ang_local


func _teletransportar_jogador(jogador: CharacterBody3D, velocidade_entrada: Vector3, altura_entrada_real: float) -> void:
	var gravidade: float = maxf(0.0, -jogador.get_gravity().y)
	var transformacao_portal: Transform3D = (
		outro_portal.global_transform
		* Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		* global_transform.affine_inverse()
	)

	var pivot := jogador.get_node_or_null("CameraPivot") as Node3D
	var camera := jogador.get_node_or_null("CameraPivot/Camera3D") as Camera3D

	var frente_saida: Vector3 = Vector3.ZERO
	var direita_saida: Vector3 = Vector3.ZERO

	if camera:
		frente_saida = -(transformacao_portal.basis * camera.global_transform.basis.z).normalized()
		direita_saida = (transformacao_portal.basis * camera.global_transform.basis.x).normalized()

	jogador.global_transform = transformacao_portal * jogador.global_transform

	if camera and pivot:
		var yaw: float
		var horizontal := Vector2(frente_saida.x, frente_saida.z)

		if horizontal.length_squared() > 0.0001:
			yaw = atan2(-frente_saida.x, -frente_saida.z)
		else:
			yaw = atan2(-direita_saida.z, direita_saida.x)

		var pitch: float = asin(clampf(frente_saida.y, -1.0, 1.0))
		pitch = clampf(pitch, deg_to_rad(-89.0), deg_to_rad(89.0))

		jogador.global_rotation = Vector3(0.0, yaw, 0.0)
		pivot.rotation = Vector3(pitch, 0.0, 0.0)
	else:
		jogador.rotation.x = 0
		jogador.rotation.z = 0

	var normal_saida: Vector3 = outro_portal.global_transform.basis.z.normalized()
	var distancia_minima: float = 0.55 + 0.50 * absf(normal_saida.y)

	var pos_saida_local: Vector3 = outro_portal.to_local(jogador.global_position)
	pos_saida_local.z = maxf(pos_saida_local.z, distancia_minima)
	jogador.global_position = outro_portal.to_global(pos_saida_local)

	var velocidade_local: Vector3 = global_transform.basis.inverse() * velocidade_entrada
	velocidade_local = velocidade_local.rotated(Vector3.UP, PI)
	var v_saida: Vector3 = outro_portal.global_transform.basis * velocidade_local
	jogador.velocity = _compensar_elevacao_piso(v_saida, altura_entrada_real, jogador.global_position.y, gravidade)

	# Notifica o controlador do jogador para preservar o impulso de saída.
	if jogador.has_method("notificar_travessia_portal"):
		jogador.call("notificar_travessia_portal")

	# Agora que posição, câmera e velocidade de saída estão definidas,
	# reposiciona o bloco segurado, se houver.
	if jogador.has_method("reposicionar_bloco_apos_travessia"):
		jogador.call("reposicionar_bloco_apos_travessia", self)
