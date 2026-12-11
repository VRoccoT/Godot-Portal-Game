extends CharacterBody3D

const SPEED = 5.0
const JUMP_VELOCITY = 4.5
const MOUSE_SENSITIVITY = 0.003
const SENSIBILIDADE_CONTROLE = 2.6
const ACELERACAO_CHAO = 30.0
const DESACELERACAO_CHAO = 24.0
const ACELERACAO_AR = 8.0
const METADE_LARGURA_PORTAL = 1.0
const METADE_ALTURA_PORTAL = 1.75
const RAIO_CAPSULA = 0.5
const SEMI_SEGMENTO_CAPSULA = 0.5
const MARGEM_TRAVESSIA = 0.02
const Z_DISPARO_CHAO = 0.65 # Ajuste entre 0.0 (centro do corpo) e 0.85 (logo após os pés tocarem)

var portal_em_travessia: Node3D = null
var superficie_excecao: StaticBody3D = null
var acabou_de_atravessar_portal: bool = false
var objeto_segurado: RigidBody3D = null
var portal_onde_bloco_esta: Node3D = null # Guarda o portal de saída caso o bloco tenha sido empurrado para o outro lado

@export var portal_a: Node3D
@export var portal_b: Node3D

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var raycast: RayCast3D = $CameraPivot/Camera3D/PortalRayCast
@onready var PontoSegurar: Marker3D = $CameraPivot/Camera3D/PontoSegurar
@onready var posicao_camera_nominal: Vector3 = camera.position

func _ready() -> void:
	# Blocos dinamicos nao devem atuar como plataformas moveis.
	platform_floor_layers = 0
	platform_wall_layers = 0
	platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_DO_NOTHING
	_desativar_portais()

func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	# Movimentação da câmera com o mouse
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera_pivot.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		camera_pivot.rotation.x = clamp(camera_pivot.rotation.x, deg_to_rad(-89), deg_to_rad(89))

	# Tecla R ou Y/Triângulo: Desativa e esconde ambos os portais
	if event.is_action_pressed("limpar_portais"):
		_desativar_portais()

	# Tecla E ou X/Quadrado: Pega ou solta o bloco
	if event.is_action_pressed("interagir"):
		if objeto_segurado:
			_soltar_objeto()
		else:
			_tentar_pegar_objeto()

	# Disparo da Portal Gun (Mouse ou Gatilhos LT/RT)
	if event.is_action_pressed("atirar_portal_a"):
		_atirar_portal(portal_a)
	elif event.is_action_pressed("atirar_portal_b"):
		_atirar_portal(portal_b)

func _tentar_pegar_objeto() -> void:
	raycast.force_raycast_update()
	if raycast.is_colliding():
		var alvo := raycast.get_collider()
		if alvo is RigidBody3D and alvo.is_in_group("carregavel"):
			if global_position.distance_to(alvo.global_position) <= 3.5:
				objeto_segurado = alvo
				portal_onde_bloco_esta = null
				objeto_segurado.set_meta("sendo_segurado", true)
				objeto_segurado.gravity_scale = 0.0
				objeto_segurado.angular_damp = 10.0
				# Impede que o bloco bloqueie o passo do jogador ao entrar de frente no portal
				add_collision_exception_with(objeto_segurado)
				objeto_segurado.add_collision_exception_with(self)

func _soltar_objeto() -> void:
	if is_instance_valid(objeto_segurado):
		objeto_segurado.set_meta("sendo_segurado", false)
		objeto_segurado.gravity_scale = 1.0
		objeto_segurado.angular_damp = 0.0
		# Restaura a colisão normal entre jogador e bloco ao soltar
		remove_collision_exception_with(objeto_segurado)
		objeto_segurado.remove_collision_exception_with(self)
	objeto_segurado = null
	portal_onde_bloco_esta = null

func _desativar_portais() -> void:
	if is_instance_valid(portal_em_travessia):
		return
	_limpar_excecoes_dos_blocos()
	if is_instance_valid(objeto_segurado) and portal_onde_bloco_esta != null:
		_soltar_objeto()
	for p in [portal_a, portal_b]:
		if is_instance_valid(p):
			p.visible = false
			p.superficie = null

func _limpar_excecoes_dos_blocos() -> void:
	for p in [portal_a, portal_b]:
		if is_instance_valid(p):
			p.liberar_todas_excecoes()

# Raio que ignora corpos dinâmicos (blocos carregáveis): o portal só pode ser colocado
# em superfícies estáticas, então um bloco na frente não "rouba" o tiro.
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
	if is_instance_valid(portal_em_travessia):
		return
	if not portal_alvo:
		return

	var origem_tiro: Vector3 = camera.global_position
	var destino_tiro: Vector3 = camera.to_global(raycast.target_position)
	var hit_tiro: Dictionary = _intersectar_ignorando_blocos(origem_tiro, destino_tiro)
	if hit_tiro.is_empty():
		return

	var hit_superficie := hit_tiro.collider as StaticBody3D
	if not hit_superficie:
		return

	var forma := hit_superficie.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if not forma or not (forma.shape is BoxShape3D):
		return

	var ponto_impacto: Vector3 = hit_tiro.position
	var normal: Vector3 = hit_tiro.normal.normalized()

	var referencia_vertical: Vector3 = Vector3.UP
	if absf(normal.y) > 0.9:
		referencia_vertical = -global_transform.basis.z
		referencia_vertical.y = 0.0
		referencia_vertical = referencia_vertical.normalized() if referencia_vertical.length_squared() > 0.001 else Vector3.FORWARD

	var eixo_x: Vector3 = referencia_vertical.cross(normal).normalized()
	var eixo_y: Vector3 = normal.cross(eixo_x).normalized()

	# 5mm de afastamento da superfície: visualmente colado, mas sem Z-fighting
	var candidato := Transform3D(
		Basis(eixo_x, eixo_y, normal),
		ponto_impacto + normal * 0.005
	)

	# Encaixa nos limites exatos da própria face e desliza para fora de colisões vizinhas
	candidato = _ajustar_portal_na_superficie(forma, candidato)
	candidato = _desencostar_de_obstrucoes(candidato, hit_superficie)

	if not _portal_cabe_na_superficie(forma, candidato):
		return

	if not _portal_sem_obstrucao(candidato, hit_superficie):
		return

	var outro: Node3D = portal_b if portal_alvo == portal_a else portal_a
	if is_instance_valid(outro) and outro.visible:
		if outro.superficie == hit_superficie:
			if _portais_sobrepostos(candidato, outro.global_transform):
				return

	# Só limpa estados dos blocos depois de validar o novo posicionamento.
	_limpar_excecoes_dos_blocos()
	if is_instance_valid(objeto_segurado) and portal_onde_bloco_esta != null:
		_soltar_objeto()
	portal_alvo.global_transform = candidato
	portal_alvo.superficie = hit_superficie
	portal_alvo.visible = true

func _ajustar_portal_na_superficie(forma: CollisionShape3D, candidato: Transform3D) -> Transform3D:
	var caixa := forma.shape as BoxShape3D
	var metade: Vector3 = caixa.size * 0.5
	var pos_local: Vector3 = forma.to_local(candidato.origin)

	var inv_basis: Basis = forma.global_transform.basis.inverse()
	var eixo_x_local: Vector3 = inv_basis * candidato.basis.x
	var eixo_y_local: Vector3 = inv_basis * candidato.basis.y
	var normal_local: Vector3 = (inv_basis * candidato.basis.z).normalized()

	for eixo in range(3):
		if absf(normal_local[eixo]) > 0.9:
			continue
		var alcance: float = absf(eixo_x_local[eixo]) * METADE_LARGURA_PORTAL + absf(eixo_y_local[eixo]) * METADE_ALTURA_PORTAL
		var limite_centro: float = metade[eixo] - alcance
		if limite_centro >= 0.0:
			pos_local[eixo] = clampf(pos_local[eixo], -limite_centro, limite_centro)

	candidato.origin = forma.to_global(pos_local)
	return candidato

func _desencostar_de_obstrucoes(candidato: Transform3D, hit_superficie: StaticBody3D) -> Transform3D:
	var space_state := get_world_3d().direct_space_state
	var normal: Vector3 = candidato.basis.z.normalized()
	var folga_minima: float = 0.002 # 2mm de folga imperceptível

	# Testa os 4 eixos tangenciais (+X, -X, +Y, -Y) e recua apenas o necessário se encostar em outro StaticBody3D
	var direcoes := [
		{"eixo": candidato.basis.x, "raio": METADE_LARGURA_PORTAL, "largura_perp": METADE_ALTURA_PORTAL * 2.0 - 0.004},
		{"eixo": -candidato.basis.x, "raio": METADE_LARGURA_PORTAL, "largura_perp": METADE_ALTURA_PORTAL * 2.0 - 0.004},
		{"eixo": candidato.basis.y, "raio": METADE_ALTURA_PORTAL, "largura_perp": METADE_LARGURA_PORTAL * 2.0 - 0.004},
		{"eixo": -candidato.basis.y, "raio": METADE_ALTURA_PORTAL, "largura_perp": METADE_LARGURA_PORTAL * 2.0 - 0.004}
	]

	for d in direcoes:
		var dir: Vector3 = d["eixo"]
		var raio: float = d["raio"]
		var largura_perp: float = d["largura_perp"]
		var perp: Vector3 = normal.cross(dir).normalized()

		# Dispara 3 raios paralelos do centro até a borda do portal (centro, +borda, -borda)
		var max_recuo: float = 0.0
		for desloc_perp in [-largura_perp * 0.5, 0.0, largura_perp * 0.5]:
			var origem_raio: Vector3 = candidato.origin + normal * 0.02 + perp * desloc_perp
			var fim_raio: Vector3 = origem_raio + dir * (raio + folga_minima)
			var query := PhysicsRayQueryParameters3D.create(origem_raio, fim_raio)
			query.exclude = [get_rid(), hit_superficie.get_rid()]
			if is_instance_valid(objeto_segurado):
				query.exclude.append(objeto_segurado.get_rid())
			query.collision_mask = raycast.collision_mask
			var hit: Dictionary = space_state.intersect_ray(query)
			if not hit.is_empty() and hit.collider is StaticBody3D:
				var dist_livre: float = origem_raio.distance_to(hit.position)
				var recuo: float = (raio + folga_minima) - dist_livre
				if recuo > max_recuo:
					max_recuo = recuo

		if max_recuo > 0.0 and max_recuo < raio:
			candidato.origin -= dir * max_recuo

	return candidato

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

	# Tolerância de 5mm para permitir StaticBody3D do tamanho exato do portal (2.0m x 3.5m)
	var tolerancia: float = 0.005

	for x in [-METADE_LARGURA_PORTAL, METADE_LARGURA_PORTAL]:
		for y in [-METADE_ALTURA_PORTAL, METADE_ALTURA_PORTAL]:
			var vertice: Vector3 = candidato * Vector3(x, y, 0.0)
			var local: Vector3 = forma.to_local(vertice)

			for eixo in range(3):
				if absf(normal_local[eixo]) > 0.9:
					continue

				if absf(local[eixo]) > metade[eixo] + tolerancia:
					return false

	return true

func _portal_sem_obstrucao(candidato: Transform3D, hit_superficie: StaticBody3D) -> bool:
	var space_state := get_world_3d().direct_space_state
	var normal: Vector3 = candidato.basis.z.normalized()

	# 1. Verifica se os 8 pontos da borda (com margem de apenas 2mm) estão apoiados na superfície atingida
	var pontos_borda := [
		Vector2(-(METADE_LARGURA_PORTAL - 0.002), -(METADE_ALTURA_PORTAL - 0.002)),
		Vector2( (METADE_LARGURA_PORTAL - 0.002), -(METADE_ALTURA_PORTAL - 0.002)),
		Vector2(-(METADE_LARGURA_PORTAL - 0.002),  (METADE_ALTURA_PORTAL - 0.002)),
		Vector2( (METADE_LARGURA_PORTAL - 0.002),  (METADE_ALTURA_PORTAL - 0.002)),
		Vector2( 0.0, -(METADE_ALTURA_PORTAL - 0.002)),
		Vector2( 0.0,  (METADE_ALTURA_PORTAL - 0.002)),
		Vector2(-(METADE_LARGURA_PORTAL - 0.002), 0.0),
		Vector2( (METADE_LARGURA_PORTAL - 0.002), 0.0)
	]
	for pt in pontos_borda:
		var frente: Vector3 = (candidato * Vector3(pt.x, pt.y, 0.0)) + normal * 0.05
		var tras: Vector3 = frente - normal * 0.20
		var hit: Dictionary = _intersectar_ignorando_blocos(frente, tras)
		if hit.is_empty() or hit.collider != hit_superficie:
			return false

	# 2. Verifica invasão de outro StaticBody3D com tolerância de apenas 2mm
	var caixa_teste := BoxShape3D.new()
	caixa_teste.size = Vector3(
		METADE_LARGURA_PORTAL * 2.0 - 0.004,
		METADE_ALTURA_PORTAL * 2.0 - 0.004,
		0.05
	)

	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = caixa_teste
	query.transform = Transform3D(candidato.basis, candidato.origin + normal * 0.03)
	query.exclude = [get_rid(), hit_superficie.get_rid()]
	query.collision_mask = raycast.collision_mask
	if is_instance_valid(objeto_segurado):
		query.exclude.append(objeto_segurado.get_rid())

	var colisoes: Array[Dictionary] = space_state.intersect_shape(query, 8)
	for c in colisoes:
		if c.collider is StaticBody3D:
			return false

	return true

func notificar_travessia_portal() -> void:
	acabou_de_atravessar_portal = true

func _physics_process(delta: float) -> void:
	# A fisica e os raycasts usam a posicao nominal, nao o ajuste visual.
	camera.position = posicao_camera_nominal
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

	# Preparação da travessia antes do movimento físico
	_preparar_travessia(delta)

	var posicao_anterior: Vector3 = global_position

	move_and_slide()

	if not _finalizar_travessia(posicao_anterior):
		_atualizar_objeto_segurado(delta)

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

func _z_disparo_portal(portal: Node3D) -> float:
	var normal_entrada: Vector3 = portal.global_transform.basis.z.normalized()
	return Z_DISPARO_CHAO if normal_entrada.y > 0.9 else 0.0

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

	# Permite passar caminhando quando o portal está encostado no piso (y = -0.75m)
	var tolerancia_inferior: float = 0.06 if (ponto_local.y < 0.0 and absf(portal.global_transform.basis.y.y) > 0.9) else 0.0

	return (
		absf(ponto_local.x) <= METADE_LARGURA_PORTAL - margem_x
		and
		ponto_local.y <= METADE_ALTURA_PORTAL - margem_y
		and
		ponto_local.y >= -(METADE_ALTURA_PORTAL - margem_y + tolerancia_inferior)
	)

func _trajetoria_valida(
	portal: Node3D,
	inicio: Vector3,
	fim: Vector3
) -> bool:
	var a: Vector3 = portal.to_local(inicio)
	var b: Vector3 = portal.to_local(fim)
	var limite: float = _folga_normal(portal)
	var z_disparo: float = _z_disparo_portal(portal)

	if a.z < z_disparo:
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

	elif b.z < z_disparo:
		t_fim = (a.z - z_disparo) / (a.z - b.z)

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
	var z_disparo: float = _z_disparo_portal(portal)

	# O jogador atravessou o plano de disparo.
	if a.z >= z_disparo and b.z <= z_disparo and a.z > b.z:
		# Altura real ao fim do passo, antes de recuar ao plano de entrada.
		var altura_entrada_real: float = global_position.y
		var t: float = (a.z - z_disparo) / (a.z - b.z)

		global_position = posicao_anterior.lerp(
			global_position,
			t
		)

		var velocidade_entrada: Vector3 = velocity

		_restaurar_colisao(false)

		portal._teletransportar_jogador(
			self,
			velocidade_entrada,
			altura_entrada_real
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
	) - MARGEM_TRAVESSIA - 0.001

	var limite_y_sup: float = METADE_ALTURA_PORTAL - maxf(
		_extensao_capsula(base.y),
		_extensao_capsula(outro.global_transform.basis.y)
	) - MARGEM_TRAVESSIA - 0.001

	var folga_chao: float = 0.06 if (absf(base.y.y) > 0.9 or absf(outro.global_transform.basis.y.y) > 0.9) else 0.0
	var limite_y_inf: float = limite_y_sup + folga_chao

	var destino: Vector3 = local + v_local * delta

	var destino_x: float = clampf(
		destino.x, -limite_x, limite_x
	)

	var destino_y: float = clampf(
		destino.y, -limite_y_inf, limite_y_sup
	)

	# Restringe apenas as componentes tangenciais.
	v_local.x = (destino_x - local.x) / delta
	v_local.y = (destino_y - local.y) / delta

	# A componente normal permanece inalterada.
	velocity = base * v_local

# Manipulação de objetos: adaptação da branch portal-recursivo.
func _liberar_excecoes_do_bloco(bloco: RigidBody3D) -> void:
	for p in [portal_a, portal_b]:
		if is_instance_valid(p):
			p.liberar_excecao_bloco(bloco)

# Esfera envolvente do cubo de lado 0.8: sqrt(3) * 0.4.
# A verificacao geometrica independe da excecao de colisao jogador/bloco.
func _folga_bloco_jogador(posicao: Vector3) -> bool:
	var eixo: Vector3 = Vector3.UP * SEMI_SEGMENTO_CAPSULA
	var ponto: Vector3 = Geometry3D.get_closest_point_to_segment(
		posicao, global_position - eixo, global_position + eixo
	)
	return posicao.distance_to(ponto) >= RAIO_CAPSULA + 0.693 + 0.025

# Verifica o volume do cubo contra as demais superficies antes de uma
# relocacao de emergencia. O jogador e verificado separadamente.
func _posicao_bloco_desimpedida(posicao: Vector3) -> bool:
	if not _folga_bloco_jogador(posicao):
		return false
	var forma := objeto_segurado.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if not forma or not forma.shape:
		return false
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = forma.shape
	query.transform = Transform3D(objeto_segurado.global_basis, posicao) * forma.transform
	query.exclude = [get_rid(), objeto_segurado.get_rid()]
	query.collision_mask = objeto_segurado.collision_mask
	query.margin = 0.02
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

# Nao transporta o bloco para um destino que coincida com o jogador.
# Normalmente basta manter o bloco no lado atual ate que haja espaco.
# Se o jogador ja tiver se deslocado sobre o bloco, procura um ponto livre
# proximo, visivel a partir da capsula, e solta o bloco nesse ponto.
func _bloquear_alvo_bloco(manter_segurado: bool = false) -> void:
	if not is_instance_valid(objeto_segurado):
		return
	var bloco: RigidBody3D = objeto_segurado
	bloco.linear_velocity = Vector3.ZERO
	bloco.angular_velocity = Vector3.ZERO
	if _folga_bloco_jogador(bloco.global_position):
		return
	var space_state := get_world_3d().direct_space_state
	var melhor: Vector3 = Vector3.ZERO
	var menor_distancia: float = INF
	var melhor_retencao: Vector3 = Vector3.ZERO
	var menor_erro_retencao: float = INF
	var frente: Vector3 = -global_transform.basis.z.normalized()
	var alvo_nominal: Vector3 = PontoSegurar.global_position
	for altura in [0.15, 0.55, 1.05]:
		for i in range(8):
			var direcao: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * float(i) / 8.0)
			var candidato: Vector3 = global_position + Vector3.UP * float(altura) + direcao * 1.30
			if not _posicao_bloco_desimpedida(candidato):
				continue
			var raio := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * float(altura), candidato)
			raio.exclude = [get_rid(), bloco.get_rid()]
			raio.collision_mask = bloco.collision_mask
			if not space_state.intersect_ray(raio).is_empty():
				continue
			var distancia: float = candidato.distance_squared_to(bloco.global_position)
			if distancia < menor_distancia:
				menor_distancia = distancia
				melhor = candidato
			# So mantem o bloco na mao em um ponto local, a frente ou ao lado.
			# Nao usa essa alternativa para contornar um portal bloqueado.
			if manter_segurado and direcao.dot(frente) >= -0.05:
				var caminho := PhysicsRayQueryParameters3D.create(bloco.global_position, candidato)
				caminho.exclude = [get_rid(), bloco.get_rid()]
				caminho.collision_mask = bloco.collision_mask
				if not space_state.intersect_ray(caminho).is_empty():
					continue
				var erro_retencao: float = candidato.distance_squared_to(alvo_nominal)
				if erro_retencao < menor_erro_retencao:
					menor_erro_retencao = erro_retencao
					melhor_retencao = candidato
	if menor_erro_retencao < INF:
		_mover_bloco_segurado(melhor_retencao, null, Vector3.ZERO)
		return
	if menor_distancia < INF:
		_mover_bloco_segurado(melhor, null, Vector3.ZERO)
		_soltar_objeto()
	# Se nao existe posicao livre, conserva a excecao para nao provocar
	# uma expulsao violenta. Reavalia no proximo passo de fisica.

func _mover_bloco_segurado(destino: Vector3, lado: Node3D, velocidade: Vector3) -> void:
	if not is_instance_valid(objeto_segurado):
		return
	var bloco: RigidBody3D = objeto_segurado
	_liberar_excecoes_do_bloco(bloco)
	portal_a.marcar_bloco_teletransportado(bloco, 0.15)
	bloco.global_position = destino
	bloco.linear_velocity = velocidade
	bloco.angular_velocity = Vector3.ZERO
	bloco.sleeping = false
	portal_onde_bloco_esta = lado

# Aplica a mesma mudanca de referencial a orientacao e a posicao do cubo
# no instante da passagem. O controlador angular cuida apenas do erro restante.
func _transformar_bloco_segurado(entrada: Node3D, destino: Vector3, lado: Node3D) -> void:
	if not is_instance_valid(objeto_segurado) or not _par_ativo(entrada):
		return
	var pose: Transform3D = entrada._mapear_para_saida(objeto_segurado.global_transform)
	_mover_bloco_segurado(destino, lado, Vector3.ZERO)
	objeto_segurado.global_basis = pose.basis.orthonormalized()
	objeto_segurado.angular_velocity = Vector3.ZERO

func _atualizar_objeto_segurado(_delta: float) -> void:
	if not is_instance_valid(objeto_segurado):
		objeto_segurado = null
		portal_onde_bloco_esta = null
		return

	var resultado: Dictionary = _calcular_destino_segurar_atraves_de_portais()
	var destino: Vector3 = resultado["destino"]
	var portal_entrada: Node3D = resultado["portal_entrada"]
	# A retencao alternativa so se aplica a manipulacao no mesmo lado.
	# Mantem a protecao original ao passar pelos portais.
	var manter_local: bool = (not is_instance_valid(portal_entrada)
		and not is_instance_valid(portal_onde_bloco_esta)
		and not is_instance_valid(portal_em_travessia))
	if not _folga_bloco_jogador(destino):
		_bloquear_alvo_bloco(manter_local)
		return
	var em_transicao: bool = objeto_segurado.get_meta("recem_teletransportado_portal", false)

	if not em_transicao:
		if is_instance_valid(portal_entrada):
			if portal_onde_bloco_esta != portal_entrada.outro_portal:
				_transformar_bloco_segurado(portal_entrada, destino, portal_entrada.outro_portal)
		elif is_instance_valid(portal_onde_bloco_esta):
			# O antigo portal de saida e agora o portal de entrada.
			_transformar_bloco_segurado(portal_onde_bloco_esta, destino, null)

	# Enquanto o alvo está do outro lado mas a transição ainda está bloqueada,
	# evita aplicar uma velocidade enorme entre posições distantes da sala.
	var lado_desejado: Node3D = portal_entrada.outro_portal if is_instance_valid(portal_entrada) else null
	if lado_desejado != portal_onde_bloco_esta:
		return

	var diferenca: Vector3 = destino - objeto_segurado.global_position
	if diferenca.length() > 5.0 and portal_onde_bloco_esta == null and not objeto_segurado.get_meta("recem_teletransportado_portal", false):
		_soltar_objeto()
		return

	var v_alvo: Vector3 = diferenca * 18.0
	var atual_pos: Vector3 = objeto_segurado.global_position
	var passo: Vector3 = v_alvo * _delta
	if passo.length_squared() > diferenca.length_squared():
		passo = diferenca
		v_alvo = passo / maxf(_delta, 0.0001)
	if not _folga_bloco_jogador(atual_pos):
		_bloquear_alvo_bloco(manter_local)
		return
	if passo.length_squared() > 0.000001:
		var eixo: Vector3 = Vector3.UP * SEMI_SEGMENTO_CAPSULA
		var pontos: PackedVector3Array = Geometry3D.get_closest_points_between_segments(
			atual_pos, atual_pos + passo, global_position - eixo, global_position + eixo
		)
		if pontos[0].distance_to(pontos[1]) < RAIO_CAPSULA + 0.693 + 0.025:
			_bloquear_alvo_bloco(manter_local)
			return
	objeto_segurado.linear_velocity = v_alvo
	var rot_alvo := Basis.looking_at(-camera.global_transform.basis.z, Vector3.UP)
	if is_instance_valid(portal_entrada):
		var t: Transform3D = portal_entrada._mapear_para_saida(Transform3D(rot_alvo, Vector3.ZERO))
		rot_alvo = t.basis

	# Controle angular em vez de sobrescrever a orientacao do corpo a cada frame.
	var atual: Quaternion = objeto_segurado.global_transform.basis.orthonormalized().get_rotation_quaternion()
	var desejada: Quaternion = rot_alvo.orthonormalized().get_rotation_quaternion()
	var erro: Quaternion = (desejada * atual.inverse()).normalized()
	var angulo: float = erro.get_angle()
	if angulo > PI:
		angulo -= TAU
	if absf(angulo) < 0.001:
		objeto_segurado.angular_velocity = Vector3.ZERO
	else:
		objeto_segurado.angular_velocity = erro.get_axis() * clampf(12.0 * angulo, -10.0, 10.0)

func reposicionar_bloco_apos_travessia(portal_entrada: Node3D) -> void:
	if not is_instance_valid(objeto_segurado):
		return
	var resultado: Dictionary = _calcular_destino_segurar_atraves_de_portais()
	var destino: Vector3 = resultado["destino"]
	var proximo_portal: Node3D = resultado["portal_entrada"]
	var lado: Node3D = proximo_portal.outro_portal if is_instance_valid(proximo_portal) else null
	if not _folga_bloco_jogador(destino):
		_bloquear_alvo_bloco()
		return

	# Se o bloco ja atravessou enquanto estava segurado, nao teletransporta de novo.
	if portal_onde_bloco_esta == portal_entrada.outro_portal and lado == null and _folga_bloco_jogador(objeto_segurado.global_position):
		portal_onde_bloco_esta = null
		objeto_segurado.linear_velocity = Vector3.ZERO
		objeto_segurado.angular_velocity = Vector3.ZERO
		return

	# Usa exatamente o mesmo alvo do controlador de sustentacao.
	_mover_bloco_segurado(destino, lado, Vector3.ZERO)

func _calcular_destino_segurar_atraves_de_portais() -> Dictionary:
	var origem_olhos: Vector3 = camera.global_position
	var destino_ideal: Vector3 = PontoSegurar.global_position
	var dir_segurar: Vector3 = destino_ideal - origem_olhos
	var dist_total: float = dir_segurar.length()
	if dist_total < 0.01:
		return {"destino": destino_ideal, "portal_entrada": null}
	var dir_norm: Vector3 = dir_segurar / dist_total
	var space_state := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(origem_olhos, destino_ideal)
	query.exclude = [get_rid(), objeto_segurado.get_rid()]
	var hit: Dictionary = space_state.intersect_ray(query)
	if hit.is_empty():
		return {"destino": destino_ideal, "portal_entrada": null}

	for p in [portal_a, portal_b]:
		if not _par_ativo(p) or p.superficie != hit.collider:
			continue
		var pos_local_hit: Vector3 = p.to_local(hit.position)
		if absf(pos_local_hit.x) >= 0.90 or absf(pos_local_hit.y) >= 1.65:
			continue
		var outro: Node3D = p.outro_portal
		# Transforma o PontoSegurar real, incluindo seus deslocamentos locais.
		var t: Transform3D = p._mapear_para_saida(Transform3D(Basis.IDENTITY, destino_ideal))
		var local_saida: Vector3 = outro.to_local(t.origin)
		# O cubo tem lado 0.8. Sua esfera envolvente tem raio ~0.693.
		# A folga conservadora evita interpenetracao em qualquer orientacao.
		local_saida.z = maxf(local_saida.z, 0.72)
		var destino: Vector3 = outro.to_global(local_saida)
		var origem_saida: Vector3 = outro.to_global(Vector3(-pos_local_hit.x, pos_local_hit.y, 0.72))
		var trecho: Vector3 = destino - origem_saida
		if trecho.length() > 0.001:
			var query_saida := PhysicsRayQueryParameters3D.create(origem_saida, destino)
			query_saida.exclude = [get_rid(), objeto_segurado.get_rid(), outro.superficie.get_rid()]
			var hit_saida: Dictionary = space_state.intersect_ray(query_saida)
			if not hit_saida.is_empty():
				var distancia: float = maxf(0.0, origem_saida.distance_to(hit_saida.position) - 0.72)
				destino = origem_saida + trecho.normalized() * distancia
		return {"destino": destino, "portal_entrada": p}

	var distancia_livre: float = maxf(0.0, origem_olhos.distance_to(hit.position) - 0.72)
	return {"destino": origem_olhos + dir_norm * distancia_livre, "portal_entrada": null}

func _process(delta: float) -> void:
	# Rotação da câmera pelo analógico direito do controle
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var olhar := Input.get_vector("olhar_esquerda", "olhar_direita", "olhar_cima", "olhar_baixo")
		if olhar.length_squared() > 0.001:
			rotate_y(-olhar.x * SENSIBILIDADE_CONTROLE * delta)
			camera_pivot.rotate_x(-olhar.y * SENSIBILIDADE_CONTROLE * delta)
			camera_pivot.rotation.x = clamp(camera_pivot.rotation.x, deg_to_rad(-89), deg_to_rad(89))

	camera.position = posicao_camera_nominal
	if not is_instance_valid(portal_em_travessia):
		return
	var portal: Node3D = portal_em_travessia
	if not _par_ativo(portal):
		return

	# Mantem a origem e os quatro cantos do plano near diante da tela.
	var menor_z: float = portal.to_local(camera.global_position).z
	var tamanho: Vector2 = get_viewport().get_visible_rect().size
	var cantos: Array[Vector2] = [Vector2.ZERO, Vector2(tamanho.x, 0.0),
		Vector2(0.0, tamanho.y), tamanho]
	for canto in cantos:
		var ponto: Vector3 = camera.project_position(canto, camera.near)
		menor_z = minf(menor_z, portal.to_local(ponto).z)
	var ajuste: float = maxf(0.0, 0.02 - menor_z)
	camera.global_position += portal.global_transform.basis.z.normalized() * ajuste
