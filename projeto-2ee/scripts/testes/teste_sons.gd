extends Control
## Painel para ouvir os sons. Abra teste_sons.tscn e aperte F6.
## Não é usado pelo jogo.

const SONS: Array[Array] = [
	["Música do menu (loop)", "musicas/musica_menu.ogg"],
	["Música da gameplay (loop)", "musicas/musica_gameplay.ogg"],
	["Ambiente de cozinha (loop)", "musicas/ambiente_cozinha_loop.ogg"],
	["Fritura (loop)", "efeitos/fritura_loop.wav"],
	["Cronômetro (loop)", "efeitos/cronometro_loop.wav"],
	["Clique de menu", "efeitos/clique_menu.wav"],
	["Sino de pedido pronto", "efeitos/sino_pedido_pronto.wav"],
	["Faca cortando", "efeitos/faca_cortando.wav"],
	["Pegar item", "efeitos/pegar_item.wav"],
	["Soltar item", "efeitos/soltar_item.wav"],
	["Novo pedido", "efeitos/novo_pedido.wav"],
	["Pedido perdido", "efeitos/pedido_perdido.wav"],
]

func _ready() -> void:
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var lista := VBoxContainer.new()
	centro.add_child(lista)
	var titulo := Label.new()
	titulo.text = "Clique para tocar ou parar. Esc fecha."
	lista.add_child(titulo)
	for som in SONS:
		var player := AudioStreamPlayer.new()
		player.stream = load("res://assets/audio/" + som[1])
		add_child(player)
		var botao := Button.new()
		botao.text = som[0]
		botao.custom_minimum_size = Vector2(320, 36)
		botao.pressed.connect(_alternar.bind(player, som[0].ends_with("(loop)")))
		lista.add_child(botao)

func _alternar(player: AudioStreamPlayer, em_loop: bool) -> void:
	if em_loop and player.playing:
		player.stop()
	else:
		player.play()

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		get_tree().quit()
