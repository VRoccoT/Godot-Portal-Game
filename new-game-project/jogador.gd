extends CharacterBody3D

const SPEED = 5.0
const JUMP_VELOCITY = 4.5
const MOUSE_SENSITIVITY = 0.003
const ACELERACAO_CHAO = 30.0
const DESACELERACAO_CHAO = 24.0
const ACELERACAO_AR = 8.0
const METADE_LARGURA_PORTAL = 1.0
const METADE_ALTURA_PORTAL = 1.75
const RAIO_CAPSULA = 0.5
const SEMI_SEGMENTO_CAPSULA = 0.5
const MARGEM_TRAVESSIA = 0.02

var portal_em_travessia: Node3D = null
var superficie_excecao: StaticBody3D = null
var acabou_de_atravessar_portal: bool = false

@export var portal_a: Node3D
@export var portal_b: Node3D

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var raycast: RayCast3D = $CameraPivot/Camera3D/PortalRayCast

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_desativar_portais()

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

	# Disparo da Portal Gun (Botão Esquerdo = Portal A | Botão Direito = Portal B)
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_atirar_portal(portal_a)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_atirar_portal(portal_b)

func _desativar_portais() -> void:
	if is_instance_valid(portal_em_travessia):
		return
	if portal_a:
		portal_a.visible = false
		portal_a.superficie = null

	if portal_b:
		portal_b.visible = false
		portal_b.superficie = null

func _atirar_portal(portal_alvo: Node3D) -> void:
	if is_instance_valid(portal_em_travessia):
		return
	if not portal_alvo:
		return

	raycast.force_raycast_update()

	if not raycast.is_colliding():
		return

	var superficie := raycast.get_collider() as StaticBody3D

	if not superficie:
		return

	var forma := superficie.get_node_or_null(
		"CollisionShape3D"
	) as CollisionShape3D

	if not forma or not (forma.shape is BoxShape3D):
		return

	var ponto_impacto: Vector3 = raycast.get_collision_point()
	var normal: Vector3 = raycast.get_collision_normal().normalized()

	if absf(normal.y) < 0.5:
		ponto_impacto.y = maxf(ponto_impacto.y, 2.20)

	var referencia_vertical: Vector3 = Vector3.UP

	if absf(normal.y) > 0.9:
		referencia_vertical = -global_transform.basis.z

	var eixo_x: Vector3 = referencia_vertical.cross(normal).normalized()
	var eixo_y: Vector3 = normal.cross(eixo_x).normalized()

	var candidato := Transform3D(
		Basis(eixo_x, eixo_y, normal),
		ponto_impacto + normal * 0.05
	)

	if not _portal_cabe_na_superficie(forma, candidato):
		return

	var outro: Node3D = portal_b if portal_alvo == portal_a else portal_a

	if is_instance_valid(outro) and outro.visible:
		if outro.superficie == superficie:
			if _portais_sobrepostos(candidato, outro.global_transform):
				return

	portal_alvo.global_transform = candidato
	portal_alvo.superficie = superficie
	portal_alvo.visible = true

func notificar_travessia_portal() -> void:
	acabou_de_atravessar_portal = true

func _physics_process(delta: float) -> void:
	var no_chao: bool = is_on_floor() and not acabou_de_atravessar_portal
	acabou_de_atravessar_portal = false

	# Gravidade
	if not no_chao:
		velocity += get_gravity() * delta

	# Salto
	if Input.is_action_just_pressed("ui_accept") and no_chao:
		velocity.y = JUMP_VELOCITY
		no_chao = false

	# Direção desejada de movimento
	var input_dir := Input.get_vector(
		"mover_esquerda",
		"mover_direita",
		"mover_frente",
		"mover_tras"
	)

	var direction := (
		transform.basis * Vector3(input_dir.x, 0, input_dir.y)
	).normalized()

	var horizontal := Vector3(velocity.x, 0.0, velocity.z)

	if no_chao:
		# Aceleração e desaceleração no chão
		if direction != Vector3.ZERO:
			horizontal = horizontal.move_toward(
				direction * SPEED,
				ACELERACAO_CHAO * delta
			)
		else:
			horizontal = horizontal.move_toward(
				Vector3.ZERO,
				DESACELERACAO_CHAO * delta
			)
	else:
		# Controle aéreo sem apagar o impulso existente
		if direction != Vector3.ZERO:
			var velocidade_direcional: float = horizontal.dot(direction)
			var velocidade_adicional: float = SPEED - velocidade_direcional

			if velocidade_adicional > 0.0:
				horizontal += direction * minf(
					ACELERACAO_AR * delta,
					velocidade_adicional
				)

	velocity.x = horizontal.x
	velocity.z = horizontal.z

	# Preservação da velocidade anterior ao impacto
	_preparar_travessia(delta)

	var posicao_anterior: Vector3 = global_position

	move_and_slide()

	_finalizar_travessia(posicao_anterior)

func _portal_cabe_na_superficie(
	forma: CollisionShape3D,
	candidato: Transform3D
) -> bool:
	var caixa := forma.shape as BoxShape3D
	var metade: Vector3 = caixa.size * 0.5

	var normal_local: Vector3 = (
		forma.global_transform.basis.inverse()
		* candidato.basis.z
	).normalized()

	var margem: float = 0.55

	for x in [-1.0, 1.0]:
		for y in [-1.75, 1.75]:
			var vertice: Vector3 = candidato * Vector3(x, y, 0.0)
			var local: Vector3 = forma.to_local(vertice)

			for eixo in range(3):
				if absf(normal_local[eixo]) > 0.9:
					continue

				var margem_eixo: float = margem

				# Permite que a borda inferior do portal
				# fique junto ao chão.
				if eixo == 1 and absf(normal_local.y) < 0.1:
					if local.y < 0.0:
						margem_eixo = 0.44

				if absf(local[eixo]) > metade[eixo] - margem_eixo:
					return false

	return true

func _portais_sobrepostos(
	a: Transform3D,
	b: Transform3D
) -> bool:
	var deslocamento: Vector3 = b.origin - a.origin

	var eixos: Array[Vector3] = [
		a.basis.x,
		a.basis.y,
		b.basis.x,
		b.basis.y
	]

	for eixo in eixos:
		var raio_a: float = (
			absf(eixo.dot(a.basis.x))
			+ 1.75 * absf(eixo.dot(a.basis.y))
		)

		var raio_b: float = (
			absf(eixo.dot(b.basis.x))
			+ 1.75 * absf(eixo.dot(b.basis.y))
		)

		if absf(deslocamento.dot(eixo)) >= raio_a + raio_b + 0.05:
			return false

	return true

func _par_ativo(portal: Node3D) -> bool:
	if not is_instance_valid(portal):
		return false

	if not portal.visible:
		return false

	if not is_instance_valid(portal.superficie):
		return false

	var outro: Node3D = portal.outro_portal

	if not is_instance_valid(outro):
		return false

	return outro.visible and is_instance_valid(outro.superficie)

func _extensao_capsula(eixo: Vector3) -> float:
	return (
		RAIO_CAPSULA
		+ SEMI_SEGMENTO_CAPSULA * absf(eixo.normalized().y)
	)

func _folga_normal(portal: Node3D) -> float:
	return _extensao_capsula(
		portal.global_transform.basis.z
	) + 0.05

func _cabe_na_abertura(
	portal: Node3D,
	ponto_local: Vector3
) -> bool:
	var margem_x: float = _extensao_capsula(
		portal.global_transform.basis.x
	) + MARGEM_TRAVESSIA

	var margem_y: float = _extensao_capsula(
		portal.global_transform.basis.y
	) + MARGEM_TRAVESSIA

	return (
		absf(ponto_local.x) <= METADE_LARGURA_PORTAL - margem_x
		and
		absf(ponto_local.y) <= METADE_ALTURA_PORTAL - margem_y
	)

func _trajetoria_valida(
	portal: Node3D,
	inicio: Vector3,
	fim: Vector3
) -> bool:
	var a: Vector3 = portal.to_local(inicio)
	var b: Vector3 = portal.to_local(fim)
	var limite: float = _folga_normal(portal)

	if a.z < 0.0:
		return false

	if minf(a.z, b.z) > limite:
		return false

	var t_inicio: float = 0.0
	var t_fim: float = 1.0

	# Considera somente o trecho próximo da superfície.
	if a.z > limite:
		t_inicio = (a.z - limite) / (a.z - b.z)

	if b.z > limite:
		t_fim = (limite - a.z) / (b.z - a.z)

	elif b.z < 0.0:
		t_fim = a.z / (a.z - b.z)

	var p1: Vector3 = a.lerp(b, t_inicio)
	var p2: Vector3 = a.lerp(b, t_fim)

	var outro: Node3D = portal.outro_portal

	return (
		_cabe_na_abertura(portal, p1)
		and _cabe_na_abertura(portal, p2)
		and _cabe_na_abertura(outro, p1)
		and _cabe_na_abertura(outro, p2)
	)

func _preparar_travessia(delta: float) -> void:
	var destino: Vector3 = global_position + velocity * delta

	# Verifica uma travessia já iniciada.
	if is_instance_valid(portal_em_travessia):
		var portal: Node3D = portal_em_travessia

		if _par_ativo(portal):
			var local: Vector3 = portal.to_local(
				global_position
			)

			# Limita o movimento lateral enquanto
			# o jogador ocupa parcialmente a abertura.
			if local.z < _folga_normal(portal):
				_limitar_movimento_na_abertura(
					portal, delta
				)

				destino = global_position + velocity * delta

			if _trajetoria_valida(
				portal,
				global_position,
				destino
			):
				return

		_restaurar_colisao(true)
		return

	# Procura uma nova travessia válida.
	for portal in [portal_a, portal_b]:
		if not _par_ativo(portal):
			continue

		var normal: Vector3 = (
			portal.global_transform.basis.z.normalized()
		)

		var aproximando: bool = velocity.dot(normal) < -0.001

		var entrada_pelo_chao: bool = (
			normal.y > 0.9
			and is_on_floor()
			and velocity.dot(normal) <= 0.001
		)

		if not aproximando and not entrada_pelo_chao:
			continue

		if not _trajetoria_valida(
			portal,
			global_position,
			destino
		):
			continue

		portal_em_travessia = portal
		superficie_excecao = portal.superficie

		add_collision_exception_with(superficie_excecao)
		return

func _restaurar_colisao(corrigir_posicao: bool) -> void:
	if corrigir_posicao and is_instance_valid(portal_em_travessia):
		var portal: Node3D = portal_em_travessia
		var local: Vector3 = portal.to_local(global_position)
		var limite: float = _folga_normal(portal)

		if local.z < limite:
			local.z = limite
			global_position = portal.to_global(local)

			var normal: Vector3 = (
				portal.global_transform.basis.z.normalized()
			)

			var componente: float = velocity.dot(normal)

			if componente < 0.0:
				velocity -= normal * componente

	if is_instance_valid(superficie_excecao):
		remove_collision_exception_with(superficie_excecao)

	superficie_excecao = null
	portal_em_travessia = null

func _finalizar_travessia(posicao_anterior: Vector3) -> bool:
	if not is_instance_valid(portal_em_travessia):
		return false

	var portal: Node3D = portal_em_travessia

	if not _par_ativo(portal):
		_restaurar_colisao(true)
		return false

	if not _trajetoria_valida(
		portal,
		posicao_anterior,
		global_position
	):
		_restaurar_colisao(true)
		return false

	var a: Vector3 = portal.to_local(posicao_anterior)
	var b: Vector3 = portal.to_local(global_position)

	# O centro do jogador atravessou o plano.
	if a.z >= 0.0 and b.z <= 0.0 and a.z > b.z:
		var t: float = a.z / (a.z - b.z)

		global_position = posicao_anterior.lerp(
			global_position,
			t
		)

		var velocidade_entrada: Vector3 = velocity

		_restaurar_colisao(false)

		portal._teletransportar_jogador(
			self,
			velocidade_entrada
		)

		return true

	# O jogador recuou e deixou completamente a abertura.
	if b.z >= _folga_normal(portal):
		_restaurar_colisao(false)

	return false

func _limitar_movimento_na_abertura(
	portal: Node3D,
	delta: float
) -> void:
	if delta <= 0.0:
		return

	var outro: Node3D = portal.outro_portal
	var base: Basis = portal.global_transform.basis

	var local: Vector3 = portal.to_local(global_position)
	var v_local: Vector3 = base.inverse() * velocity

	var limite_x: float = METADE_LARGURA_PORTAL - maxf(
		_extensao_capsula(base.x),
		_extensao_capsula(outro.global_transform.basis.x)
	) - MARGEM_TRAVESSIA

	var limite_y: float = METADE_ALTURA_PORTAL - maxf(
		_extensao_capsula(base.y),
		_extensao_capsula(outro.global_transform.basis.y)
	) - MARGEM_TRAVESSIA

	# Pequena tolerância para evitar erros numéricos.
	limite_x -= 0.001
	limite_y -= 0.001

	var destino: Vector3 = local + v_local * delta

	var destino_x: float = clampf(
		destino.x, -limite_x, limite_x
	)

	var destino_y: float = clampf(
		destino.y, -limite_y, limite_y
	)

	# Restringe apenas as componentes tangenciais.
	v_local.x = (destino_x - local.x) / delta
	v_local.y = (destino_y - local.y) / delta

	# A componente normal permanece inalterada.
	velocity = base * v_local
