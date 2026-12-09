extends CharacterBody3D

const SPEED = 5.0
const JUMP_VELOCITY = 4.5
const MOUSE_SENSITIVITY = 0.003
const ACELERACAO_CHAO = 30.0
const DESACELERACAO_CHAO = 24.0
const ACELERACAO_AR = 8.0

var acabou_de_atravessar_portal: bool = false
var velocidade_impacto_chao: Vector3 = Vector3.ZERO
var frame_impacto_chao: int = -1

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
	if portal_a:
		portal_a.visible = false
	if portal_b:
		portal_b.visible = false

func _atirar_portal(portal_alvo: Node3D) -> void:
	if not portal_alvo or not raycast.is_colliding():
		return

	var ponto_impacto: Vector3 = raycast.get_collision_point()
	var normal_parede: Vector3 = raycast.get_collision_normal()

	portal_alvo.visible = true
	
	# Evita que a base do portal afunde no chão
	if abs(normal_parede.y) < 0.5:
		ponto_impacto.y = max(ponto_impacto.y, 1.75)

	portal_alvo.global_position = ponto_impacto + (normal_parede * 0.05)

	if normal_parede.is_equal_approx(Vector3.UP) or normal_parede.is_equal_approx(Vector3.DOWN):
		var frente_jogador: Vector3 = -global_transform.basis.z
		portal_alvo.look_at(portal_alvo.global_position - normal_parede, frente_jogador)
	else:
		portal_alvo.look_at(portal_alvo.global_position - normal_parede, Vector3.UP)

func notificar_travessia_portal() -> void:
	acabou_de_atravessar_portal = true
	velocidade_impacto_chao = Vector3.ZERO
	frame_impacto_chao = -1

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
	var estava_no_chao: bool = no_chao
	var velocidade_antes_colisao: Vector3 = velocity

	move_and_slide()

	if not is_on_floor():
		velocidade_impacto_chao = Vector3.ZERO
		frame_impacto_chao = -1

	elif not estava_no_chao:
		velocidade_impacto_chao = velocidade_antes_colisao
		frame_impacto_chao = Engine.get_physics_frames()

	elif frame_impacto_chao >= 0:
		if Engine.get_physics_frames() - frame_impacto_chao > 4:
			velocidade_impacto_chao = Vector3.ZERO
			frame_impacto_chao = -1

func obter_velocidade_entrada_portal() -> Vector3:
	if is_on_floor() and frame_impacto_chao >= 0:
		var idade: int = Engine.get_physics_frames() - frame_impacto_chao

		if idade <= 4 and velocidade_impacto_chao.y < -0.2:
			var velocidade_recuperada: Vector3 = velocidade_impacto_chao

			velocidade_impacto_chao = Vector3.ZERO
			frame_impacto_chao = -1

			return velocidade_recuperada

	return velocity
