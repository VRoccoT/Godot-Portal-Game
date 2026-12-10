extends CharacterBody3D

const SPEED = 5.0
const JUMP_VELOCITY = 4.5
const MOUSE_SENSITIVITY = 0.003
const VELOCIDADE_MAXIMA = 25.0

# Física de movimento suave e controle aéreo
const ACELERACAO_CHAO = 35.0
const DESACELERACAO_CHAO = 28.0
const ACELERACAO_AR = 10.0

# Preservação de inércia / Fling
const TEMPO_INERCIA_PORTAL = 0.20

# Dimensões de segurança da moldura do portal
const METADE_LARGURA_PORTAL = 1.0
const METADE_ALTURA_PORTAL = 1.75
const RAIO_CAPSULA = 0.45

var velocidade_anterior: Vector3 = Vector3.ZERO
var objeto_segurado: RigidBody3D = null
var portal_onde_bloco_esta: Node3D = null

var inercia_portal_restante: float = 0.0
var velocidade_impacto_chao: Vector3 = Vector3.ZERO
var frame_impacto_chao: int = -1

@export var portal_a: Node3D
@export var portal_b: Node3D

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var raycast: RayCast3D = $CameraPivot/Camera3D/PortalRayCast
@onready var PontoSegurar: Marker3D = get_node_or_null("CameraPivot/Camera3D/PontoSegurar")

# Asset 3D do personagem
@onready var model: Node3D = get_node_or_null("CharacterBody3D")
@onready var anim_player: AnimationPlayer = get_node_or_null("CharacterBody3D/AnimationPlayer")

func _ready() -> void:
	add_to_group("jogador")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	platform_on_leave = PLATFORM_ON_LEAVE_DO_NOTHING
	_configurar_modelo_3d()
	_desativar_portais()

func _configurar_modelo_3d() -> void:
	if not is_instance_valid(model):
		return
	# Desativa colisores internos do asset para não interferir com blocos segurados ou portais
	for filho in model.find_children("*", "", true, false):
		if filho is CollisionObject3D:
			filho.collision_layer = 0
			filho.collision_mask = 0

func _unhandled_input(event: InputEvent) -> void:
	# Movimentação da câmera com o mouse
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera_pivot.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		camera_pivot.rotation.x = clamp(camera_pivot.rotation.x, deg_to_rad(-89), deg_to_rad(89))
	
	# Pausar/Liberar Mouse com ESC
	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Tecla R: Desativa e esconde ambos os portais
	if event.is_action_pressed("limpar_portais"):
		_desativar_portais()

	# Tecla E: Pega ou solta o bloco
	if event.is_action_pressed("interagir") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if objeto_segurado:
			_soltar_objeto()
		else:
			_tentar_pegar_objeto()

	# Disparo da Portal Gun (Botão Esquerdo = Portal A | Botão Direito = Portal B)
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_atirar_portal(portal_a)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_atirar_portal(portal_b)

func _tentar_pegar_objeto() -> void:
	if raycast.is_colliding():
		var alvo := raycast.get_collider()
		if alvo is RigidBody3D and alvo.is_in_group("carregavel"):
			if global_position.distance_to(alvo.global_position) <= 3.5:
				objeto_segurado = alvo
				portal_onde_bloco_esta = null
				objeto_segurado.set_meta("sendo_segurado", true)
				objeto_segurado.linear_velocity = Vector3.ZERO
				objeto_segurado.angular_velocity = Vector3.ZERO
				objeto_segurado.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
				objeto_segurado.freeze = true
				add_collision_exception_with(objeto_segurado)
				objeto_segurado.add_collision_exception_with(self)

func _soltar_objeto() -> void:
	if is_instance_valid(objeto_segurado):
		objeto_segurado.set_meta("sendo_segurado", false)
		objeto_segurado.freeze = false
		objeto_segurado.gravity_scale = 1.0
		objeto_segurado.linear_damp = 0.0
		objeto_segurado.angular_damp = 0.0
		objeto_segurado.sleeping = false
		objeto_segurado.linear_velocity = velocity * 0.6
		remove_collision_exception_with(objeto_segurado)
		objeto_segurado.remove_collision_exception_with(self)
	objeto_segurado = null
	portal_onde_bloco_esta = null

func _desativar_portais() -> void:
	for p in [portal_a, portal_b]:
		if p:
			if p.has_method("liberar_todas_excecoes"):
				p.liberar_todas_excecoes()
			elif p.has_method("_garantir_colisao_restaurada"):
				p._garantir_colisao_restaurada(self)
			if "parede_apoiada" in p:
				p.parede_apoiada = null
			if "jogador_na_area" in p:
				p.jogador_na_area = null
			p.visible = false

func preservar_inercia_portal() -> void:
	inercia_portal_restante = TEMPO_INERCIA_PORTAL

func obter_velocidade_entrada_portal() -> Vector3:
	if is_on_floor() and frame_impacto_chao >= 0:
		var idade: int = Engine.get_physics_frames() - frame_impacto_chao
		if idade <= 4 and velocidade_impacto_chao.y < -0.2:
			var recuperada: Vector3 = velocidade_impacto_chao
			velocidade_impacto_chao = Vector3.ZERO
			frame_impacto_chao = -1
			return recuperada
	return velocidade_anterior if velocidade_anterior.length() > velocity.length() else velocity

func _intersectar_ignorando_blocos(origem: Vector3, destino: Vector3) -> Dictionary:
	var space_state := get_world_3d().direct_space_state
	var excluidos: Array[RID] = [get_rid()]
	if is_instance_valid(objeto_segurado):
		excluidos.append(objeto_segurado.get_rid())
	for i in 16:
		var query := PhysicsRayQueryParameters3D.create(origem, destino)
		query.exclude = excluidos
		query.collision_mask = raycast.collision_mask
		var hit: Dictionary = space_state.intersect_ray(query)
		if hit.is_empty():
			return hit
		var col: Object = hit.collider
		if col is RigidBody3D:
			excluidos.append((col as RigidBody3D).get_rid())
			continue
		return hit
	return {}

func _atirar_portal(portal_alvo: Node3D) -> void:
	if not portal_alvo:
		return

	var origem_tiro: Vector3 = camera.global_position
	var destino_tiro: Vector3 = camera.to_global(raycast.target_position)
	var hit_tiro: Dictionary = _intersectar_ignorando_blocos(origem_tiro, destino_tiro)
	if hit_tiro.is_empty():
		return

	var ponto_impacto: Vector3 = hit_tiro.position
	var normal_parede: Vector3 = hit_tiro.normal.normalized()
	var colisor_atingido := hit_tiro.collider as CollisionObject3D

	var vetor_up: Vector3 = Vector3.UP
	if absf(normal_parede.y) > 0.9:
		vetor_up = -global_transform.basis.z
		vetor_up.y = 0
		vetor_up = vetor_up.normalized() if vetor_up.length_squared() > 0.001 else Vector3.FORWARD

	var eixo_direita: Vector3 = vetor_up.cross(normal_parede).normalized()
	var eixo_cima: Vector3 = normal_parede.cross(eixo_direita).normalized()

	# 1. Empurra o portal para dentro caso alguma borda encoste em parede perpendicular (quinas internas)
	var origem_teste: Vector3 = ponto_impacto + (normal_parede * 0.15)
	var ajuste_posicao: Vector3 = Vector3.ZERO
	var checagens_laterais := [
		{ "dir": eixo_direita, "raio": 1.02 },
		{ "dir": -eixo_direita, "raio": 1.02 },
		{ "dir": eixo_cima, "raio": 1.77 },
		{ "dir": -eixo_cima, "raio": 1.77 }
	]

	for c in checagens_laterais:
		var dir: Vector3 = c["dir"]
		var raio: float = c["raio"]
		var hit: Dictionary = _intersectar_ignorando_blocos(origem_teste, origem_teste + dir * raio)
		if not hit.is_empty():
			var dist_encontrada: float = origem_teste.distance_to(hit.position)
			ajuste_posicao -= dir * (raio - dist_encontrada)

	var centro_ajustado: Vector3 = ponto_impacto + ajuste_posicao

	# 2. Valida se TODA a área do portal (2.0m x 3.5m) tem superfície sólida atrás
	var pontos_contorno := [
		Vector2(-0.98, -1.72), Vector2(0.98, -1.72),
		Vector2(-0.98,  1.72), Vector2(0.98,  1.72),
		Vector2( 0.00, -1.72), Vector2(0.00,  1.72),
		Vector2(-0.98,  0.00), Vector2(0.98,  0.00)
	]

	for pt in pontos_contorno:
		var ponto_frente: Vector3 = centro_ajustado + (eixo_direita * pt.x) + (eixo_cima * pt.y) + (normal_parede * 0.12)
		var ponto_tras: Vector3 = ponto_frente - (normal_parede * 0.25)
		var hit_apoio: Dictionary = _intersectar_ignorando_blocos(ponto_frente, ponto_tras)
		if hit_apoio.is_empty():
			return
		if hit_apoio.normal.normalized().dot(normal_parede) < 0.95:
			return
		var profundidade_diff: float = absf((hit_apoio.position - centro_ajustado).dot(normal_parede))
		if profundidade_diff > 0.08:
			return

	var nova_posicao: Vector3 = centro_ajustado + (normal_parede * 0.05)

	# 3. Impede sobrepor o outro portal ativo
	var outro_portal: Node3D = portal_b if portal_alvo == portal_a else portal_a
	if outro_portal and outro_portal.visible:
		var normal_outro: Vector3 = outro_portal.global_transform.basis.z.normalized()
		if normal_parede.dot(normal_outro) > 0.8:
			var pos_no_outro: Vector3 = outro_portal.to_local(nova_posicao)
			if absf(pos_no_outro.x) < 2.1 and absf(pos_no_outro.y) < 3.6 and absf(pos_no_outro.z) < 0.5:
				return

	if portal_alvo.has_method("liberar_todas_excecoes"):
		portal_alvo.liberar_todas_excecoes()
	elif portal_alvo.has_method("_garantir_colisao_restaurada"):
		portal_alvo._garantir_colisao_restaurada(self)
	if "jogador_na_area" in portal_alvo:
		portal_alvo.jogador_na_area = null

	if "parede_apoiada" in portal_alvo and portal_alvo.parede_apoiada:
		remove_collision_exception_with(portal_alvo.parede_apoiada)

	if "parede_apoiada" in portal_alvo:
		portal_alvo.parede_apoiada = colisor_atingido

	portal_alvo.visible = true
	portal_alvo.global_position = nova_posicao
	portal_alvo.look_at(portal_alvo.global_position - normal_parede, vetor_up)

func _physics_process(delta: float) -> void:
	# Gravidade
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Pulo (Espaço)
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Movimentação suave respeitando janela de inércia pós-portal
	if inercia_portal_restante > 0.0:
		inercia_portal_restante = maxf(0.0, inercia_portal_restante - delta)
	else:
		var input_dir := Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")
		var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		var horizontal := Vector3(velocity.x, 0.0, velocity.z)

		if is_on_floor():
			if direction != Vector3.ZERO:
				horizontal = horizontal.move_toward(direction * SPEED, ACELERACAO_CHAO * delta)
			else:
				horizontal = horizontal.move_toward(Vector3.ZERO, DESACELERACAO_CHAO * delta)
		else:
			if direction != Vector3.ZERO:
				var velocidade_direcional: float = horizontal.dot(direction)
				var velocidade_adicional: float = SPEED - velocidade_direcional
				if velocidade_adicional > 0.0:
					horizontal += direction * minf(ACELERACAO_AR * delta, velocidade_adicional)
			else:
				horizontal = horizontal.move_toward(Vector3.ZERO, 0.5 * delta)

		velocity.x = horizontal.x
		velocity.z = horizontal.z

	# Contenção lateral quando o jogador está atravessando a abertura de um portal
	_limitar_movimento_na_moldura_ativa(delta)

	# Trava no limite máximo (Velocidade Terminal)
	if velocity.length() > VELOCIDADE_MAXIMA:
		velocity = velocity.normalized() * VELOCIDADE_MAXIMA

	var estava_no_chao: bool = is_on_floor()
	velocidade_anterior = velocity
	move_and_slide()

	# Impede que blocos (RigidBody3D) caindo na cabeça ou encostando arremessem o jogador
	_neutralizar_impulso_de_rigidbodies()

	# Controle cinemático do bloco segurado (zero oscilação/flicker e respeita paredes)
	if is_instance_valid(objeto_segurado):
		var resultado_alvo: Dictionary = _calcular_destino_segurar_atraves_de_portais()
		var destino: Vector3 = resultado_alvo["destino"]
		var portal_atravessado: Node3D = resultado_alvo["portal_entrada"]

		# Caso 1 (IDA): PontoSegurar cruzou o portal -> envia o bloco para a saída
		if portal_atravessado != null:
			if portal_onde_bloco_esta != portal_atravessado.outro_portal and not objeto_segurado.get_meta("recem_teletransportado_portal", false):
				objeto_segurado.set_meta("recem_teletransportado_portal", true)
				objeto_segurado.global_position = destino
				portal_onde_bloco_esta = portal_atravessado.outro_portal
				get_tree().create_timer(0.15).timeout.connect(func():
					if is_instance_valid(objeto_segurado):
						objeto_segurado.set_meta("recem_teletransportado_portal", false)
				)
		# Caso 2 (VOLTA): Jogador recuou e o PontoSegurar voltou para o lado de origem -> traz o bloco de volta
		elif portal_onde_bloco_esta != null and not objeto_segurado.get_meta("recem_teletransportado_portal", false):
			objeto_segurado.set_meta("recem_teletransportado_portal", true)
			objeto_segurado.global_position = destino
			portal_onde_bloco_esta = null
			get_tree().create_timer(0.15).timeout.connect(func():
				if is_instance_valid(objeto_segurado):
					objeto_segurado.set_meta("recem_teletransportado_portal", false)
			)

		var diferenca: Vector3 = destino - objeto_segurado.global_position
		if diferenca.length() > 5.0 and portal_onde_bloco_esta == null and not objeto_segurado.get_meta("recem_teletransportado_portal", false):
			_soltar_objeto()
		else:
			var passo: Vector3 = diferenca * clampf(25.0 * delta, 0.0, 1.0)
			objeto_segurado.move_and_collide(passo)
			var rot_alvo := Basis.looking_at(-camera.global_transform.basis.z, Vector3.UP)
			objeto_segurado.global_transform.basis = objeto_segurado.global_transform.basis.slerp(rot_alvo, clampf(15.0 * delta, 0.0, 1.0))
	else:
		objeto_segurado = null
		portal_onde_bloco_esta = null

	# Rastreia impacto no chão para flings
	if not is_on_floor():
		velocidade_impacto_chao = Vector3.ZERO
		frame_impacto_chao = -1
	elif not estava_no_chao:
		velocidade_impacto_chao = velocidade_anterior
		frame_impacto_chao = Engine.get_physics_frames()
	elif frame_impacto_chao >= 0 and Engine.get_physics_frames() - frame_impacto_chao > 4:
		velocidade_impacto_chao = Vector3.ZERO
		frame_impacto_chao = -1

	_atualizar_animacoes()

# Cancela impulsos espúrios gerados quando um RigidBody3D cai sobre o jogador ou o empurra
func _neutralizar_impulso_de_rigidbodies() -> void:
	var tocou_rigidbody := false
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		if col and col.get_collider() is RigidBody3D:
			tocou_rigidbody = true
			break

	if not tocou_rigidbody:
		return

	velocity.x = velocidade_anterior.x
	velocity.z = velocidade_anterior.z
	if velocity.y > maxf(velocidade_anterior.y, 0.0):
		velocity.y = maxf(velocidade_anterior.y, 0.0)

func _limitar_movimento_na_moldura_ativa(delta: float) -> void:
	if delta <= 0.0:
		return
	for p in [portal_a, portal_b]:
		if p and p.visible and "parede_excecao_jogador" in p and p.parede_excecao_jogador != null:
			var local: Vector3 = p.to_local(global_position)
			if local.z < 0.95:
				var base: Basis = p.global_transform.basis
				var v_local: Vector3 = base.inverse() * velocity
				var limite_x: float = METADE_LARGURA_PORTAL - RAIO_CAPSULA
				var limite_y: float = METADE_ALTURA_PORTAL - RAIO_CAPSULA
				var destino_x: float = clampf(local.x + v_local.x * delta, -limite_x, limite_x)
				var destino_y: float = clampf(local.y + v_local.y * delta, -limite_y, limite_y)
				v_local.x = (destino_x - local.x) / delta
				v_local.y = (destino_y - local.y) / delta
				velocity = base * v_local
				break

func _atualizar_animacoes() -> void:
	if not is_instance_valid(anim_player):
		return
	var vel_horizontal := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor():
		if anim_player.has_animation("Jump") and anim_player.current_animation != "Jump":
			anim_player.play("Jump")
	elif vel_horizontal > 0.25:
		if anim_player.has_animation("Run") and anim_player.current_animation != "Run":
			anim_player.play("Run")
	else:
		if anim_player.has_animation("Idle") and anim_player.current_animation != "Idle":
			anim_player.play("Idle")

func _calcular_destino_segurar_atraves_de_portais() -> Dictionary:
	var origem_olhos: Vector3 = camera.global_position
	var destino_ideal: Vector3 = PontoSegurar.global_position if is_instance_valid(PontoSegurar) else (origem_olhos + (-camera.global_transform.basis.z * 2.0))
	var dir_segurar: Vector3 = destino_ideal - origem_olhos
	var dist_total: float = dir_segurar.length()

	if dist_total < 0.01:
		return { "destino": destino_ideal, "portal_entrada": null }

	var dir_norm: Vector3 = dir_segurar / dist_total
	var space_state := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(origem_olhos, destino_ideal)
	query.exclude = [get_rid()]
	if is_instance_valid(objeto_segurado):
		query.exclude.append(objeto_segurado.get_rid())
	var hit: Dictionary = space_state.intersect_ray(query)

	if hit.is_empty():
		return { "destino": destino_ideal, "portal_entrada": null }

	for p in [portal_a, portal_b]:
		if p and p.visible and "outro_portal" in p and p.outro_portal and p.outro_portal.visible:
			if "parede_apoiada" in p and p.parede_apoiada == hit.collider:
				var pos_local_hit: Vector3 = p.to_local(hit.position)
				if absf(pos_local_hit.x) < 0.90 and absf(pos_local_hit.y) < 1.65:
					var outro: Node3D = p.outro_portal
					var dist_percorrida: float = origem_olhos.distance_to(hit.position)
					var dist_restante: float = max(0.55, dist_total - dist_percorrida)

					var pos_saida_base: Vector3 = outro.to_global(Vector3(-pos_local_hit.x, pos_local_hit.y, 0.0))
					var dir_local_portal: Vector3 = p.global_transform.basis.inverse() * dir_norm
					dir_local_portal = dir_local_portal.rotated(Vector3.UP, PI)
					var dir_saida: Vector3 = (outro.global_transform.basis * dir_local_portal).normalized()

					var destino_projetado: Vector3 = pos_saida_base + (dir_saida * dist_restante)

					var query_saida := PhysicsRayQueryParameters3D.create(pos_saida_base + outro.global_transform.basis.z * 0.1, destino_projetado)
					query_saida.exclude = [get_rid()]
					if is_instance_valid(objeto_segurado):
						query_saida.exclude.append(objeto_segurado.get_rid())
					if "parede_apoiada" in outro and outro.parede_apoiada:
						query_saida.exclude.append(outro.parede_apoiada.get_rid())
					var hit_saida: Dictionary = space_state.intersect_ray(query_saida)
					if not hit_saida.is_empty():
						destino_projetado = hit_saida.position - (dir_saida * 0.5)

					return { "destino": destino_projetado, "portal_entrada": p }

	# Garante que o bloco nunca recue para menos de 1.35m dos olhos (evita entrar dentro do jogador)
	var dist_segura: float = maxf(1.35, origem_olhos.distance_to(hit.position) - 0.55)
	return { "destino": origem_olhos + (dir_norm * dist_segura), "portal_entrada": null }
