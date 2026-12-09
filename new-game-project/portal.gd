extends Node3D

@export var outro_portal: Node3D 
@export var cor_da_borda: Color = Color(0.0, 0.65, 1.0)
@export var id_portal: String = "A"

@onready var tela_portal: MeshInstance3D = $TelaPortal
@onready var sub_viewport: SubViewport = $SubViewport
@onready var minha_camera: Camera3D = $SubViewport/CameraDoPortal
@onready var area_travessia: Area3D = $AreaTravessia

var camera_do_jogador: Camera3D
var recem_teletransportado: bool = false 
var material_portal: ShaderMaterial
var parede_apoiada: CollisionObject3D = null
var excecao_ativa: bool = false

var jogador_na_area: CharacterBody3D = null
var lado_anterior: float = 0.0
var corpos_na_area: Dictionary = {}

func _ready() -> void:
	process_priority = 100
	sub_viewport.size = get_viewport().size
	get_viewport().size_changed.connect(func(): sub_viewport.size = get_viewport().size)
	
	var mat_base: ShaderMaterial = null
	if tela_portal.material_override is ShaderMaterial:
		mat_base = tela_portal.material_override
	elif tela_portal.material_overlay is ShaderMaterial:
		mat_base = tela_portal.material_overlay
	else:
		mat_base = tela_portal.get_active_material(0) as ShaderMaterial

	if mat_base:
		material_portal = mat_base.duplicate() as ShaderMaterial
		tela_portal.material_override = material_portal
		material_portal.set_shader_parameter("cor_borda", cor_da_borda)

func _garantir_colisao_restaurada(corpo: PhysicsBody3D) -> void:
	if corpo and parede_apoiada:
		if corpo == jogador_na_area and excecao_ativa:
			corpo.remove_collision_exception_with(parede_apoiada)
			excecao_ativa = false
		elif corpos_na_area.get(corpo, false):
			corpo.remove_collision_exception_with(parede_apoiada)
			corpos_na_area[corpo] = false

func _process(_delta: float) -> void:
	var par_completo: bool = visible and outro_portal != null and outro_portal.visible
	
	if material_portal:
		material_portal.set_shader_parameter("portal_ativo", par_completo)
	
	if not par_completo:
		return

	if not camera_do_jogador:
		camera_do_jogador = get_viewport().get_camera_3d()
		return

	_atualizar_perspectiva_portal()

func _physics_process(_delta: float) -> void:
	if not visible or not outro_portal or not outro_portal.visible:
		if jogador_na_area:
			_garantir_colisao_restaurada(jogador_na_area)
			jogador_na_area = null
		for body in corpos_na_area.keys():
			if is_instance_valid(body):
				_garantir_colisao_restaurada(body)
		corpos_na_area.clear()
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
		var dentro_da_moldura: bool = abs(pos_local.x) < 1.05 and abs(pos_local.y) < 1.80 and pos_local.z > -0.6
		
		if not dentro_da_moldura:
			_garantir_colisao_restaurada(jogador_na_area)
		else:
			if not excecao_ativa and parede_apoiada:
				jogador_na_area.add_collision_exception_with(parede_apoiada)
				excecao_ativa = true

			var margem_cruzamento: float = 1.02 if abs(normal_entrada.y) > 0.5 else 0.42
			if pos_local.z <= margem_cruzamento:
				_teletransportar_jogador(jogador_na_area)

	# 2. Processa Blocos (RigidBody3D) na AreaTravessia
	for body in corpos_atuais:
		if body is RigidBody3D and not body.get_meta("recem_teletransportado_portal", false):
			var pos_bloco_local: Vector3 = to_local(body.global_position)
			var bloco_na_moldura: bool = abs(pos_bloco_local.x) < 1.05 and abs(pos_bloco_local.y) < 1.80 and pos_bloco_local.z > -0.6
			
			if bloco_na_moldura:
				# Dá exceção de colisão com a parede para o bloco passar livremente pela moldura (segurado ou solto)
				if not corpos_na_area.get(body, false) and parede_apoiada:
					body.add_collision_exception_with(parede_apoiada)
					corpos_na_area[body] = true
				
				# Só teletransporta o bloco sozinho se ele NÃO estiver sendo segurado (evita loop com PontoSegurar)
				if not body.get_meta("sendo_segurado", false) and pos_bloco_local.z <= 0.15:
					_teletransportar_rigidbody(body)
			else:
				_garantir_colisao_restaurada(body)

	for body in corpos_na_area.keys():
		if not is_instance_valid(body) or not (body in corpos_atuais):
			if is_instance_valid(body):
				_garantir_colisao_restaurada(body)
			corpos_na_area.erase(body)

func _atualizar_perspectiva_portal() -> void:
	var transform_local: Transform3D = global_transform.affine_inverse() * camera_do_jogador.global_transform
	var transform_saida: Transform3D = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * transform_local

	minha_camera.global_transform = outro_portal.global_transform * transform_saida
	minha_camera.fov = camera_do_jogador.fov
	minha_camera.far = camera_do_jogador.far
	minha_camera.cull_mask = 0xFFFFF

	var prefixo: String = "corte_a_" if id_portal.strip_edges().to_upper() == "A" else "corte_b_"
	var normal_saida: Vector3 = outro_portal.global_transform.basis.z.normalized()
	RenderingServer.global_shader_parameter_set(prefixo + "pos", outro_portal.global_position)
	RenderingServer.global_shader_parameter_set(prefixo + "normal", normal_saida)
	RenderingServer.global_shader_parameter_set(prefixo + "cam", minha_camera.global_position)

	var normal_cam: Vector3 = -minha_camera.global_transform.basis.z.normalized()
	var cantos_locais := [
		Vector3(-1.0, -1.75, 0.0),
		Vector3( 1.0, -1.75, 0.0),
		Vector3(-1.0,  1.75, 0.0),
		Vector3( 1.0,  1.75, 0.0)
	]

	var menor_distancia: float = INF
	for canto in cantos_locais:
		var pos_global_canto: Vector3 = outro_portal.to_global(canto)
		var dist: float = (pos_global_canto - minha_camera.global_position).dot(normal_cam)
		if dist < menor_distancia:
			menor_distancia = dist

	minha_camera.near = max(0.05, menor_distancia - 0.1)
	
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
	
	_garantir_colisao_restaurada(jogador)
	jogador_na_area = null
	
	var vel_real: Vector3 = jogador.velocity
	if "velocidade_anterior" in jogador and jogador.velocidade_anterior.length() > vel_real.length():
		vel_real = jogador.velocidade_anterior

	var local_transform: Transform3D = global_transform.affine_inverse() * jogador.global_transform
	local_transform.origin.z = 0.0
	
	var transform_saida: Transform3D = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * local_transform
	var nova_transform: Transform3D = outro_portal.global_transform * transform_saida
	
	var frente: Vector3 = -nova_transform.basis.z
	frente.y = 0
	if frente.length_squared() > 0.001:
		frente = frente.normalized()
		jogador.global_transform.basis = Basis.looking_at(frente, Vector3.UP)
	
	var normal_saida: Vector3 = outro_portal.global_transform.basis.z.normalized()
	if abs(normal_saida.y) > 0.5:
		jogador.global_position = outro_portal.global_position + (normal_saida * 1.15)
	else:
		jogador.global_position = nova_transform.origin + (normal_saida * 0.85)

	# Se o jogador estiver segurando um bloco, posiciona o bloco na frente da câmera na saída
	if "objeto_segurado" in jogador and is_instance_valid(jogador.objeto_segurado):
		var bloco: RigidBody3D = jogador.objeto_segurado
		bloco.set_meta("recem_teletransportado_portal", true)
		_garantir_colisao_restaurada(bloco)
		corpos_na_area.erase(bloco)

		if "portal_onde_bloco_esta" in jogador:
			jogador.portal_onde_bloco_esta = null

		var ref_visao: Node3D = jogador.camera if ("camera" in jogador and is_instance_valid(jogador.camera)) else jogador
		var dir_frente: Vector3 = -ref_visao.global_transform.basis.z.normalized()
		var origem_olhos: Vector3 = ref_visao.global_position

		var query := PhysicsRayQueryParameters3D.create(origem_olhos, origem_olhos + dir_frente * 2.0)
		query.exclude = [jogador, bloco]
		var hit: Dictionary = jogador.get_world_3d().direct_space_state.intersect_ray(query)

		if not hit.is_empty():
			bloco.global_position = hit.position - (dir_frente * 0.5)
		else:
			bloco.global_position = origem_olhos + (dir_frente * 1.8)

		bloco.linear_velocity = jogador.velocity
		bloco.angular_velocity = Vector3.ZERO

		get_tree().create_timer(0.2).timeout.connect(func():
			if is_instance_valid(bloco):
				bloco.set_meta("recem_teletransportado_portal", false)
		)
	
	var limite_velocidade: float = 25.0
	if "VELOCIDADE_MAXIMA" in jogador:
		limite_velocidade = jogador.VELOCIDADE_MAXIMA
		
	var rapidez_entrada: float = clamp(vel_real.length(), 3.5, limite_velocidade)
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

	await get_tree().create_timer(0.15).timeout
	outro_portal.recem_teletransportado = false
