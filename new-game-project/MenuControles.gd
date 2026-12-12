extends CanvasLayer

@onready var painel: Control = $PanelContainer
@onready var btn_jogar: Button = $PanelContainer/VBoxContainer/BtnJogar
@onready var lbl_teclado: RichTextLabel = $PanelContainer/VBoxContainer/HBoxContainer/LblTeclado
@onready var lbl_controle: RichTextLabel = $PanelContainer/VBoxContainer/HBoxContainer/LblControle

func _ready() -> void:
	# Garante que a UI funcione mesmo com o jogo pausado
	process_mode = Node.PROCESS_MODE_ALWAYS
	_preencher_textos()
	btn_jogar.pressed.connect(_iniciar_jogo)
	_abrir_menu()

func _preencher_textos() -> void:
	lbl_teclado.bbcode_enabled = true
	lbl_teclado.text = """[b][color=#38bdf8]TECLADO E MOUSE[/color][/b]

[b]W A S D[/b] — Mover
[b]Mouse[/b] — Olhar
[b]Espaço[/b] — Pular
[b]Botão Esquerdo[/b] — Portal Azul
[b]Botão Direito[/b] — Portal Laranja
[b]E[/b] — Pegar / Soltar Cubo
[b]R[/b] — Limpar Portais
[b]ESC[/b] — Abrir / Fechar Menu"""

	lbl_controle.bbcode_enabled = true
	lbl_controle.text = """[b][color=#fb923c]CONTROLE (GAMEPAD)[/color][/b]

[b]Analógico Esquerdo[/b] — Mover
[b]Analógico Direito[/b] — Olhar
[b]A / X (Sul)[/b] — Pular
[b]LB / L1[/b] — Portal Azul
[b]RB / R1[/b] — Portal Laranja
[b]X / Quadrado (Oeste)[/b] — Pegar / Soltar Cubo
[b]Y / Triângulo (Norte)[/b] — Limpar Portais
[b]Start / Options[/b] — Abrir / Fechar Menu"""

func _abrir_menu() -> void:
	painel.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	btn_jogar.grab_focus()

func _iniciar_jogo() -> void:
	# Nao reaproveita o botao de confirmacao como salto.
	var jogador := get_parent().get_node_or_null("Jogador")
	if is_instance_valid(jogador) and jogador.has_method("bloquear_pulo_ate_soltar"):
		jogador.call("bloquear_pulo_ate_soltar")
	painel.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if painel.visible:
			_iniciar_jogo()
		else:
			_abrir_menu()
		get_viewport().set_input_as_handled()
	elif painel.visible and event.is_action_pressed("ui_accept"):
		_iniciar_jogo()
		get_viewport().set_input_as_handled()
