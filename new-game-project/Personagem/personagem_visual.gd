extends Node3D

@onready var jogador: CharacterBody3D = get_parent() as CharacterBody3D
@onready var anim: AnimationPlayer = find_child("AnimationPlayer", true, false) as AnimationPlayer

func _ready() -> void:
	# A camera principal nao enxerga a camada 2; as cameras dos portais sim.
	for malha in find_children("*", "MeshInstance3D", true, false):
		(malha as MeshInstance3D).layers = 2
	if anim:
		for nome in ["Idle", "Run"]:
			if anim.has_animation(nome):
				anim.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
		if anim.has_animation("Idle"):
			anim.play("Idle")

func _process(_delta: float) -> void:
	if not is_instance_valid(jogador) or not is_instance_valid(anim):
		return
	var velocidade_horizontal := Vector2(jogador.velocity.x, jogador.velocity.z).length()
	var alvo: String = "Run" if jogador.is_on_floor() and velocidade_horizontal > 0.3 else "Idle"
	if anim.has_animation(alvo) and anim.current_animation != alvo:
		anim.play(alvo, 0.12)
