extends Node3D

@export var outro_portal: Node3D 

@onready var tela_portal: MeshInstance3D = $TelaPortal
@onready var sub_viewport: SubViewport = $SubViewport
@onready var minha_camera: Camera3D = $SubViewport/CameraDoPortal

var camera_do_jogador: Camera3D
var recem_teletransportado: bool = false 
var material_portal: ShaderMaterial

func _ready() -> void:
	sub_viewport.size = get_viewport().size
	get_viewport().size_changed.connect(func(): sub_viewport.size = get_viewport().size)
	
	# Pega a referência do ShaderMaterial (seja no Material Override ou Overlay)
	if tela_portal.material_override is ShaderMaterial:
		material_portal = tela_portal.material_override
	elif tela_portal.material_overlay is ShaderMaterial:
		material_portal = tela_portal.material_overlay
	else:
		material_portal = tela_portal.get_active_material(0) as ShaderMaterial

func _process(_delta: float) -> void:
	# Verifica se ESTE portal e o OUTRO portal estão abertos ao mesmo tempo
	var par_completo: bool = visible and outro_portal != null and outro_portal.visible
	
	# Alterna entre a imagem em tempo real e a cor cinza no Shader
	if material_portal:
		material_portal.set_shader_parameter("portal_ativo", par_completo)
	
	# Se o par não estiver completo, não precisa calcular a câmera nem gastar processamento
	if not par_completo:
		return

	if not camera_do_jogador:
		camera_do_jogador = get_viewport().get_camera_3d()
		return

	_atualizar_perspectiva_portal()

func _atualizar_perspectiva_portal() -> void:
	var transform_local: Transform3D = global_transform.affine_inverse() * camera_do_jogador.global_transform
	var transform_saida: Transform3D = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * transform_local

	minha_camera.global_transform = outro_portal.global_transform * transform_saida
	minha_camera.fov = camera_do_jogador.fov
	minha_camera.far = camera_do_jogador.far

	var vetor_ate_portal: Vector3 = outro_portal.global_position - minha_camera.global_position
	var normal_outro_portal: Vector3 = outro_portal.global_transform.basis.z
	var distancia_perpendicular: float = abs(vetor_ate_portal.dot(normal_outro_portal))
	
	minha_camera.near = max(0.05, distancia_perpendicular - 0.05)


func _on_area_travessia_body_entered(_body: Node3D) -> void:
	# A entrada na área não deve causar teletransporte imediato.
	pass

func _physics_process(_delta: float) -> void:
	if not visible or not is_instance_valid(outro_portal):
		return

	if not outro_portal.visible or recem_teletransportado:
		return

	var normal_portal: Vector3 = global_transform.basis.z.normalized()

	for corpo in $AreaTravessia.get_overlapping_bodies():
		if corpo is CharacterBody3D:
			var pos_local: Vector3 = to_local(corpo.global_position)

			# Deve estar na frente e próximo ao plano do portal.
			var limite_distancia: float = 0.70 + 0.50 * absf(normal_portal.y)

			if pos_local.z <= 0.0 or pos_local.z > limite_distancia:
				continue

			# Deve estar suficientemente centralizado na abertura.
			if absf(pos_local.x) > 0.55:
				continue
			if absf(pos_local.y) > 0.85:
				continue


			var aproximacao_normal: bool = corpo.velocity.dot(normal_portal) < -0.2

			var entrada_pelo_chao: bool = (
				normal_portal.y > 0.9
				and corpo.is_on_floor()
				and corpo.velocity.dot(normal_portal) <= 0.2
			)

			if not aproximacao_normal and not entrada_pelo_chao:
				continue

			var velocidade_entrada: Vector3 = corpo.velocity

			if entrada_pelo_chao and corpo.has_method("obter_velocidade_entrada_portal"):
				velocidade_entrada = corpo.call("obter_velocidade_entrada_portal")

			_teletransportar_jogador(corpo, velocidade_entrada)
			break

func _teletransportar_jogador(jogador: CharacterBody3D, velocidade_entrada: Vector3) -> void:
	outro_portal.recem_teletransportado = true
	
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
	jogador.velocity = outro_portal.global_transform.basis * velocidade_local

	# Notifica o controlador do jogador para preservar o impulso de saída.
	if jogador.has_method("notificar_travessia_portal"):
		jogador.call("notificar_travessia_portal")

	await get_tree().create_timer(0.15).timeout
	outro_portal.recem_teletransportado = false
