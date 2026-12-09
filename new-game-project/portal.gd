extends Node3D

@export var outro_portal: Node3D 

@onready var tela_portal: MeshInstance3D = $TelaPortal
@onready var sub_viewport: SubViewport = $SubViewport
@onready var minha_camera: Camera3D = $SubViewport/CameraDoPortal

var camera_do_jogador: Camera3D
var recem_teletransportado: bool = false 
var material_portal: ShaderMaterial

func _ready() -> void:
	# SCREEN_UV exige que a SubViewport tenha exatamente a mesma resolução da tela do jogo
	sub_viewport.size = get_viewport().size
	get_viewport().size_changed.connect(func(): sub_viewport.size = get_viewport().size)
	
	if tela_portal.material_override is ShaderMaterial:
		material_portal = tela_portal.material_override
	elif tela_portal.material_overlay is ShaderMaterial:
		material_portal = tela_portal.material_overlay
	else:
		material_portal = tela_portal.get_active_material(0) as ShaderMaterial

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

func _atualizar_perspectiva_portal() -> void:
	# 1. Pega posição e rotação da câmera do jogador relativas a ESTE portal
	var transform_local: Transform3D = global_transform.affine_inverse() * camera_do_jogador.global_transform
	
	# 2. Gira 180 graus no eixo Y para apontar para fora do portal de saída
	var transform_saida: Transform3D = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * transform_local

	# 3. Aplica na câmera do portal no espaço global do OUTRO portal
	minha_camera.global_transform = outro_portal.global_transform * transform_saida
	
	# 4. Igualdade estrita de FOV e planos de corte para escala 1:1 (sem zoom artificial)
	minha_camera.fov = camera_do_jogador.fov
	minha_camera.far = camera_do_jogador.far

	# 5. Corta a parede atrás do portal de destino para não bloquear a visão quando você se afasta
	var vetor_ate_portal: Vector3 = outro_portal.global_position - minha_camera.global_position
	var normal_outro_portal: Vector3 = outro_portal.global_transform.basis.z
	var distancia_perpendicular: float = abs(vetor_ate_portal.dot(normal_outro_portal))
	
	minha_camera.near = max(0.05, distancia_perpendicular - 0.05)

func _on_area_travessia_body_entered(body: Node3D) -> void:
	if not visible or not outro_portal or not outro_portal.visible or recem_teletransportado:
		return

	if body is CharacterBody3D:
		_teletransportar_jogador(body)

func _teletransportar_jogador(jogador: CharacterBody3D) -> void:
	outro_portal.recem_teletransportado = true
	
	var local_transform: Transform3D = global_transform.affine_inverse() * jogador.global_transform
	var transform_saida: Transform3D = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * local_transform
	jogador.global_transform = outro_portal.global_transform * transform_saida
	
	jogador.rotation.x = 0
	jogador.rotation.z = 0
	jogador.global_position += outro_portal.global_transform.basis.z * 0.5
	
	var velocidade_local: Vector3 = global_transform.basis.inverse() * jogador.velocity
	velocidade_local = velocidade_local.rotated(Vector3.UP, PI)
	jogador.velocity = outro_portal.global_transform.basis * velocidade_local

	await get_tree().create_timer(0.15).timeout
	outro_portal.recem_teletransportado = false
