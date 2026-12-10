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
var recem_teletransportado: bool = false 
var material_portal: ShaderMaterial
var parede_apoiada: CollisionObject3D = null
# Guarda a parede exata com a qual o jogador está ignorando colisão, mesmo que o portal mude de lugar
var parede_excecao_jogador: CollisionObject3D = null

# --- Recursão --------------------------------------------------------------
const MAX_NIVEIS: int = 4
const PRIMEIRO_BIT_PORTAL: int = 10
const ESCALA_RESOLUCAO: Array[float] = [1.0, 0.75, 0.5, 0.4]
const MASCARA_CENARIO: int = 0x3FF # bits 0..9: cenário, jogador, blocos
const LONGE: Vector3 = Vector3(1.0e9, 1.0e9, 1.0e9)

var cadeia: int = 0 # 0 = portal A, 1 = portal B
var niveis: Array[Dictionary] = [] # { viewport, camera, malha, material }
var mascara_minhas_camadas: int = 0
var corrige_tonemap: float = 1.0

var jogador_na_area: CharacterBody3D = null
var lado_anterior: float = 0.0
var corpos_na_area: Dictionary = {}

func _bit_camada(nivel: int) -> int:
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

	if minha_camera.environment:
		corrige_tonemap = maxf(0.01, minha_camera.environment.tonemap_exposure)

	for k in range(1, profundidade_recursao + 1):
		mascara_minhas_camadas |= _bit_camada(k)

	niveis.append({
		"viewport": sub_viewport,
		"camera": minha_camera,
		"malha": tela_portal,
		"material": null,
	})

	# Níveis 2..N criados dinamicamente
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

	for i in niveis.size():
		var n: Dictionary = niveis[i]
		var nivel: int = i + 1
		var malha: MeshInstance3D = n["malha"]
		malha.layers = _bit_camada(nivel)
		if mat_base:
			var mat: ShaderMaterial = mat_base.duplicate() as ShaderMaterial
			mat.set_shader_parameter("cor_borda", cor_da_borda)
			mat.set_shader_parameter("portal_texture", (n["viewport"] as SubViewport).get_texture())
			if nivel >= 2:
				mat.set_shader_parameter("correcao_contraste", 2.4)
				mat.set_shader_parameter("divisor_exposicao", corrige_tonemap)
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

func _acordar(corpo: Object) -> void:
	if corpo is RigidBody3D and is_instance_valid(corpo):
		(corpo as RigidBody3D).sleeping = false

func _garantir_colisao_restaurada(corpo: PhysicsBody3D) -> void:
	if not corpo:
		return
	if corpo is CharacterBody3D:
		if is_instance_valid(parede_excecao_jogador):
			corpo.remove_collision_exception_with(parede_excecao_jogador)
		parede_excecao_jogador = null
	else:
		var parede: Object = corpos_na_area.get(corpo, null)
		if parede != null:
			if is_instance_valid(parede):
				corpo.remove_collision_exception_with(parede)
			corpos_na_area[corpo] = null
			_acordar(corpo)

func liberar_todas_excecoes() -> void:
	if jogador_na_area:
		_garantir_colisao_restaurada(jogador_na_area)
	elif is_instance_valid(parede_excecao_jogador):
		for c in get_tree().get_nodes_in_group("jogador"):
			if c is PhysicsBody3D:
				c.remove_collision_exception_with(parede_excecao_jogador)
		parede_excecao_jogador = null
	for body in corpos_na_area.keys():
		if is_instance_valid(body):
			_garantir_colisao_restaurada(body)
	corpos_na_area.clear()

func _process(_delta: float) -> void:
	if not camera_do_jogador:
		camera_do_jogador = get_viewport().get_camera_3d()
		if not camera_do_jogador:
			return

	camera_do_jogador.cull_mask = (camera_do_jogador.cull_mask & ~mascara_minhas_camadas) | _bit_camada(1)

	var par_completo: bool = visible and outro_portal != null and outro_portal.visible

	for n in niveis:
		var mat: ShaderMaterial = n["material"]
		if mat:
			mat.set_shader_parameter("portal_ativo", par_completo)

	if not par_completo:
		for n in niveis:
			(n["viewport"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
		return

	_atualizar_perspectiva_portal()

func _mapear_para_saida(t: Transform3D) -> Transform3D:
	var local_t: Transform3D = global_transform.affine_inverse() * t
	return outro_portal.global_transform * (Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * local_t)

func _portal_visivel_pela_camera(cam: Camera3D) -> bool:
	var normal_este: Vector3 = global_transform.basis.z.normalized()
	if (cam.global_position - global_position).dot(normal_este) <= 0.0:
		return false
	var raio: float = 2.1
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

	for i in niveis.size():
		var n: Dictionary = niveis[i]
		var vp: SubViewport = n["viewport"]
		var cam: Camera3D = n["camera"]
		var nome_global: String = prefixo + ("cam" if i == 0 else "cam%d" % (i + 1))

		var ativo: bool = (i == 0) or _portal_visivel_pela_camera(camera_anterior)
		if not ativo:
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			RenderingServer.global_shader_parameter_set(nome_global, LONGE)
			continue

		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS

		cam.global_transform = _mapear_para_saida(transform_anterior)
		cam.fov = camera_do_jogador.fov
		cam.far = camera_do_jogador.far

		var mascara: int = MASCARA_CENARIO
		if i + 1 < niveis.size():
			mascara |= _bit_camada(i + 2)
		cam.cull_mask = mascara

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

func _physics_process(_delta: float) -> void:
	if not visible or not outro_portal or not outro_portal.visible:
		liberar_todas_excecoes()
		jogador_na_area = null
		return

	var corpos_atuais := area_travessia.get_overlapping_bodies()

	# 1. Processa o Jogador na AreaTravessia
	var jogador_encontrado: CharacterBody3D = null
	for body in corpos_atuais:
		if body is CharacterBody3D:
			jogador_encontrado = body
			break

	if jogador_encontrado != jogador_na_area:
		if jogador_na_area:
			_garantir_colisao_restaurada(jogador_na_area)
		jogador_na_area = jogador_encontrado

	if jogador_na_area and not recem_teletransportado:
		var pos_local: Vector3 = to_local(jogador_na_area.global_position)
		var normal_entrada: Vector3 = global_transform.basis.z.normalized()
		var no_chao_ou_teto: bool = absf(normal_entrada.y) > 0.5

		# No chão/teto, a origem do jogador fica ~1.0m acima dos pés; usamos 1.40m para detectar antes do impacto
		var limite_z_moldura: float = 1.40 if no_chao_ou_teto else 0.95
		var dentro_da_moldura: bool = absf(pos_local.x) < 1.00 and absf(pos_local.y) < 1.75 and pos_local.z > -0.6 and pos_local.z < limite_z_moldura
		
		if not dentro_da_moldura:
			_garantir_colisao_restaurada(jogador_na_area)
		else:
			if parede_excecao_jogador == null and parede_apoiada:
				jogador_na_area.add_collision_exception_with(parede_apoiada)
				parede_excecao_jogador = parede_apoiada

			var margem_cruzamento: float = 1.15 if no_chao_ou_teto else 0.58
			if pos_local.z <= margem_cruzamento:
				var vel_teste: Vector3 = jogador_na_area.obter_velocidade_entrada_portal() if jogador_na_area.has_method("obter_velocidade_entrada_portal") else jogador_na_area.velocity
				var aproximando: bool = vel_teste.dot(normal_entrada) < 0.15
				var entrada_pelo_chao: bool = normal_entrada.y > 0.5 and pos_local.z <= 1.15

				if aproximando or entrada_pelo_chao:
					_teletransportar_jogador(jogador_na_area)

	# 2. Processa Blocos (RigidBody3D) na AreaTravessia
	for body in corpos_atuais:
		if body is RigidBody3D and not body.get_meta("recem_teletransportado_portal", false):
			var pos_bloco_local: Vector3 = to_local(body.global_position)
			var bloco_na_moldura: bool = absf(pos_bloco_local.x) < 1.00 and absf(pos_bloco_local.y) < 1.75 and pos_bloco_local.z > -0.6 and pos_bloco_local.z < 0.95
			
			if bloco_na_moldura:
				if corpos_na_area.get(body, null) == null and parede_apoiada:
					body.add_collision_exception_with(parede_apoiada)
					corpos_na_area[body] = parede_apoiada
					_acordar(body)
				
				if not body.get_meta("sendo_segurado", false) and pos_bloco_local.z <= 0.35:
					_teletransportar_rigidbody(body)
			else:
				_garantir_colisao_restaurada(body)

	for body in corpos_na_area.keys():
		if not is_instance_valid(body) or not (body in corpos_atuais):
			if is_instance_valid(body):
				_garantir_colisao_restaurada(body)
			corpos_na_area.erase(body)

func _on_area_travessia_body_entered(body: Node3D) -> void:
	if body is CharacterBody3D:
		jogador_na_area = body
		lado_anterior = to_local(body.global_position).z

func _on_area_travessia_body_exited(body: Node3D) -> void:
	if body is PhysicsBody3D:
		_garantir_colisao_restaurada(body)
		if body == jogador_na_area:
			jogador_na_area = null
		corpos_na_area.erase(body)

func _teletransportar_rigidbody(bloco: RigidBody3D) -> void:
	bloco.set_meta("recem_teletransportado_portal", true)
	_garantir_colisao_restaurada(bloco)
	if outro_portal.has_method("_garantir_colisao_restaurada"):
		outro_portal._garantir_colisao_restaurada(bloco)
	corpos_na_area.erase(bloco)

	var local_transform: Transform3D = global_transform.affine_inverse() * bloco.global_transform
	local_transform.origin.z = 0.0
	var transform_saida: Transform3D = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * local_transform
	var nova_transform: Transform3D = outro_portal.global_transform * transform_saida

	var normal_saida: Vector3 = outro_portal.global_transform.basis.z.normalized()
	bloco.global_transform = nova_transform
	bloco.global_position += normal_saida * 0.65

	var vel_local: Vector3 = global_transform.basis.inverse() * bloco.linear_velocity
	vel_local = vel_local.rotated(Vector3.UP, PI)
	bloco.linear_velocity = outro_portal.global_transform.basis * vel_local

	var ang_local: Vector3 = global_transform.basis.inverse() * bloco.angular_velocity
	ang_local = ang_local.rotated(Vector3.UP, PI)
	bloco.angular_velocity = outro_portal.global_transform.basis * ang_local

	await get_tree().create_timer(0.15).timeout
	if is_instance_valid(bloco):
		bloco.set_meta("recem_teletransportado_portal", false)

func _teletransportar_jogador(jogador: CharacterBody3D) -> void:
	outro_portal.recem_teletransportado = true
	
	# Restaura imediatamente a colisão do CSG antes de posicionar na saída
	_garantir_colisao_restaurada(jogador)
	if outro_portal.has_method("_garantir_colisao_restaurada"):
		outro_portal._garantir_colisao_restaurada(jogador)
	jogador_na_area = null
	
	# Recupera a velocidade real de entrada (incluindo impacto recente no piso para flings)
	var vel_real: Vector3 = jogador.velocity
	if jogador.has_method("obter_velocidade_entrada_portal"):
		vel_real = jogador.obter_velocidade_entrada_portal()
	elif "velocidade_anterior" in jogador and jogador.velocidade_anterior.length() > vel_real.length():
		vel_real = jogador.velocidade_anterior

	var transformacao_portal: Transform3D = _mapear_para_saida(jogador.global_transform)

	# Transformação 3D completa de Yaw + Pitch da câmera
	var pivot := jogador.get_node_or_null("CameraPivot") as Node3D
	var cam := jogador.get_node_or_null("CameraPivot/Camera3D") as Camera3D

	if cam and pivot:
		var frente_cam_saida: Vector3 = -(
			outro_portal.global_transform.basis
			* Basis(Vector3.UP, PI)
			* global_transform.basis.inverse()
			* cam.global_transform.basis.z
		).normalized()
		var direita_cam_saida: Vector3 = (
			outro_portal.global_transform.basis
			* Basis(Vector3.UP, PI)
			* global_transform.basis.inverse()
			* cam.global_transform.basis.x
		).normalized()

		var yaw: float
		var horizontal := Vector2(frente_cam_saida.x, frente_cam_saida.z)
		if horizontal.length_squared() > 0.0001:
			yaw = atan2(-frente_cam_saida.x, -frente_cam_saida.z)
		else:
			yaw = atan2(-direita_cam_saida.z, direita_cam_saida.x)

		var pitch: float = clampf(asin(clampf(frente_cam_saida.y, -1.0, 1.0)), deg_to_rad(-89.0), deg_to_rad(89.0))
		jogador.global_rotation = Vector3(0.0, yaw, 0.0)
		pivot.rotation = Vector3(pitch, 0.0, 0.0)
	else:
		var frente: Vector3 = -transformacao_portal.basis.z
		frente.y = 0.0
		if frente.length_squared() > 0.001:
			jogador.global_transform.basis = Basis.looking_at(frente.normalized(), Vector3.UP)
	
	# Posição segura na saída com folga suficiente para não prender no CSG
	var local_pos: Vector3 = global_transform.affine_inverse() * jogador.global_position
	local_pos.z = 0.0
	var pos_saida_base: Vector3 = outro_portal.global_transform * Vector3(-local_pos.x, local_pos.y, 0.0)

	var normal_saida: Vector3 = outro_portal.global_transform.basis.z.normalized()
	if absf(normal_saida.y) > 0.5:
		jogador.global_position = outro_portal.global_position + (normal_saida * 1.25)
	else:
		jogador.global_position = pos_saida_base + (normal_saida * 0.95)

	# Reposiciona bloco segurado na frente da câmera na saída
	if "objeto_segurado" in jogador and is_instance_valid(jogador.objeto_segurado):
		var bloco: RigidBody3D = jogador.objeto_segurado
		bloco.set_meta("recem_teletransportado_portal", true)
		_garantir_colisao_restaurada(bloco)
		if outro_portal.has_method("_garantir_colisao_restaurada"):
			outro_portal._garantir_colisao_restaurada(bloco)
		corpos_na_area.erase(bloco)

		if "portal_onde_bloco_esta" in jogador:
			jogador.portal_onde_bloco_esta = null

		var ref_visao: Node3D = (cam as Node3D) if is_instance_valid(cam) else (jogador as Node3D)
		var dir_frente: Vector3 = -ref_visao.global_transform.basis.z.normalized()
		var origem_olhos: Vector3 = ref_visao.global_position

		var query := PhysicsRayQueryParameters3D.create(origem_olhos, origem_olhos + dir_frente * 2.0)
		query.exclude = [jogador.get_rid(), bloco.get_rid()]
		var hit: Dictionary = jogador.get_world_3d().direct_space_state.intersect_ray(query)

		if not hit.is_empty():
			bloco.global_position = hit.position - (dir_frente * 0.5)
		else:
			bloco.global_position = origem_olhos + (dir_frente * 1.8)

		if not bloco.freeze:
			bloco.linear_velocity = jogador.velocity
			bloco.angular_velocity = Vector3.ZERO

		get_tree().create_timer(0.2).timeout.connect(func():
			if is_instance_valid(bloco):
				bloco.set_meta("recem_teletransportado_portal", false)
		)
	
	# Transforma o vetor velocidade mantendo magnitude (Fling)
	var limite_velocidade: float = jogador.VELOCIDADE_MAXIMA if "VELOCIDADE_MAXIMA" in jogador else 25.0
	var rapidez_entrada: float = clampf(vel_real.length(), 3.5, limite_velocidade)
	var vel_local: Vector3 = global_transform.basis.inverse() * vel_real
	vel_local = vel_local.rotated(Vector3.UP, PI)
	var vel_saida: Vector3 = outro_portal.global_transform.basis * vel_local
	
	if vel_saida.dot(normal_saida) <= 0.1:
		vel_saida = normal_saida * rapidez_entrada
	else:
		vel_saida = vel_saida.normalized() * rapidez_entrada
		
	jogador.velocity = vel_saida
	if "velocidade_anterior" in jogador:
		jogador.velocidade_anterior = vel_saida

	if jogador.has_method("preservar_inercia_portal"):
		jogador.preservar_inercia_portal()

	await get_tree().create_timer(0.15).timeout
	outro_portal.recem_teletransportado = false
