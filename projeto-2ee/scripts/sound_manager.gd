extends Node

const MUSIC_MENU := preload("res://assets/audio/musicas/musica_menu.ogg")
const MUSIC_GAMEPLAY := preload("res://assets/audio/musicas/musica_gameplay.ogg")
const MUSIC_KITCHEN_AMBIENCE := preload("res://assets/audio/musicas/ambiente_cozinha_loop.ogg")

const SFX_MENU_CLICK := preload("res://assets/audio/efeitos/clique_menu.wav")
const SFX_TIMER_LOOP := preload("res://assets/audio/efeitos/cronometro_loop.wav")
const SFX_CUT := preload("res://assets/audio/efeitos/faca_cortando.wav")
const SFX_FRY_LOOP := preload("res://assets/audio/efeitos/fritura_loop.wav")
const SFX_NEW_ORDER := preload("res://assets/audio/efeitos/novo_pedido.wav")
const SFX_ORDER_LOST := preload("res://assets/audio/efeitos/pedido_perdido.wav")
const SFX_PICKUP_ITEM := preload("res://assets/audio/efeitos/pegar_item.wav")
const SFX_ORDER_READY := preload("res://assets/audio/efeitos/sino_pedido_pronto.wav")
const SFX_DROP_ITEM := preload("res://assets/audio/efeitos/soltar_item.wav")

const GAMEPLAY_MUSIC_DB: float = -4.0
const KITCHEN_AMBIENCE_DB: float = -16.0
const MENU_MUSIC_DB: float = -4.0
const GAMEPLAY_BUS_NAME: StringName = &"GameplayMusic"
const MUFFLED_CUTOFF_HZ: float = 650.0
const MUFFLED_VOLUME_DB: float = -6.0

var _menu_music_player: AudioStreamPlayer
var _gameplay_music_player: AudioStreamPlayer
var _kitchen_ambience_player: AudioStreamPlayer

var _pausable_sfx_root: Node
var _timer_loop_player: AudioStreamPlayer
var _frying_loop_player: AudioStreamPlayer
var _sfx_players: Dictionary = {}

var _frying_count: int = 0
var _gameplay_bus_idx: int = -1
var _muffle_effect_idx: int = -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_gameplay_bus()

	_menu_music_player = _create_player(MUSIC_MENU, MENU_MUSIC_DB, self)
	_gameplay_music_player = _create_player(MUSIC_GAMEPLAY, GAMEPLAY_MUSIC_DB, self)
	_gameplay_music_player.bus = GAMEPLAY_BUS_NAME
	_kitchen_ambience_player = _create_player(MUSIC_KITCHEN_AMBIENCE, KITCHEN_AMBIENCE_DB, self)
	_kitchen_ambience_player.bus = GAMEPLAY_BUS_NAME

	_pausable_sfx_root = Node.new()
	_pausable_sfx_root.name = "PausableSFX"
	_pausable_sfx_root.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_pausable_sfx_root)

	_timer_loop_player = _create_player(SFX_TIMER_LOOP, -4.0, _pausable_sfx_root)
	_frying_loop_player = _create_player(SFX_FRY_LOOP, -6.0, _pausable_sfx_root)

	_sfx_players["menu_click"] = _create_player(SFX_MENU_CLICK, 0.0, self)
	_sfx_players["cut"] = _create_player(SFX_CUT, 0.0, _pausable_sfx_root)
	_sfx_players["new_order"] = _create_player(SFX_NEW_ORDER, 0.0, _pausable_sfx_root)
	_sfx_players["order_lost"] = _create_player(SFX_ORDER_LOST, 0.0, self)
	_sfx_players["pickup"] = _create_player(SFX_PICKUP_ITEM, 0.0, _pausable_sfx_root)
	_sfx_players["order_ready"] = _create_player(SFX_ORDER_READY, 0.0, _pausable_sfx_root)
	_sfx_players["drop"] = _create_player(SFX_DROP_ITEM, 0.0, _pausable_sfx_root)

	get_tree().node_added.connect(_on_node_added)
	_connect_buttons_recursive(get_tree().root)

func _create_player(stream: AudioStream, volume_db: float, parent: Node) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	parent.add_child(player)
	return player

func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		_connect_button(node as BaseButton)

func _connect_buttons_recursive(node: Node) -> void:
	if node is BaseButton:
		_connect_button(node as BaseButton)
	for child in node.get_children():
		_connect_buttons_recursive(child)

func _connect_button(button: BaseButton) -> void:
	if not button.pressed.is_connected(play_menu_click):
		button.pressed.connect(play_menu_click)

func _setup_gameplay_bus() -> void:
	_gameplay_bus_idx = AudioServer.get_bus_index(GAMEPLAY_BUS_NAME)
	if _gameplay_bus_idx == -1:
		AudioServer.add_bus()
		_gameplay_bus_idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_gameplay_bus_idx, GAMEPLAY_BUS_NAME)
		AudioServer.set_bus_send(_gameplay_bus_idx, &"Master")

	_muffle_effect_idx = -1
	for i in range(AudioServer.get_bus_effect_count(_gameplay_bus_idx)):
		if AudioServer.get_bus_effect(_gameplay_bus_idx, i) is AudioEffectLowPassFilter:
			_muffle_effect_idx = i
			break

	if _muffle_effect_idx == -1:
		var low_pass := AudioEffectLowPassFilter.new()
		low_pass.cutoff_hz = MUFFLED_CUTOFF_HZ
		low_pass.resonance = 0.5
		AudioServer.add_bus_effect(_gameplay_bus_idx, low_pass)
		_muffle_effect_idx = AudioServer.get_bus_effect_count(_gameplay_bus_idx) - 1

	AudioServer.set_bus_effect_enabled(_gameplay_bus_idx, _muffle_effect_idx, false)

func set_gameplay_muffled(muffled: bool) -> void:
	if _gameplay_bus_idx == -1:
		return
	if _muffle_effect_idx != -1:
		AudioServer.set_bus_effect_enabled(_gameplay_bus_idx, _muffle_effect_idx, muffled)
	AudioServer.set_bus_volume_db(_gameplay_bus_idx, MUFFLED_VOLUME_DB if muffled else 0.0)

func play_menu_music() -> void:
	set_gameplay_muffled(false)
	stop_gameplay_loops()
	if _gameplay_music_player.playing:
		_gameplay_music_player.stop()
	if _kitchen_ambience_player.playing:
		_kitchen_ambience_player.stop()
	if not _menu_music_player.playing:
		_menu_music_player.play()

func play_gameplay_music() -> void:
	set_gameplay_muffled(false)
	if _menu_music_player.playing:
		_menu_music_player.stop()
	if not _gameplay_music_player.playing:
		_gameplay_music_player.play()
	if not _kitchen_ambience_player.playing:
		_kitchen_ambience_player.play()

func stop_all_music() -> void:
	set_gameplay_muffled(false)
	stop_gameplay_loops()
	if _menu_music_player.playing:
		_menu_music_player.stop()
	if _gameplay_music_player.playing:
		_gameplay_music_player.stop()
	if _kitchen_ambience_player.playing:
		_kitchen_ambience_player.stop()

func stop_gameplay_loops() -> void:
	_frying_count = 0
	if _timer_loop_player.playing:
		_timer_loop_player.stop()
	if _frying_loop_player.playing:
		_frying_loop_player.stop()

func play_menu_click() -> void:
	_play_sfx("menu_click")

func play_cut() -> void:
	_play_sfx("cut")

func play_new_order() -> void:
	_play_sfx("new_order")

func play_order_lost() -> void:
	_play_sfx("order_lost")

func play_pickup_item() -> void:
	_play_sfx("pickup")

func play_order_ready() -> void:
	_play_sfx("order_ready")

func play_drop_item() -> void:
	_play_sfx("drop")

func set_timer_warning(active: bool) -> void:
	if active:
		if not _timer_loop_player.playing:
			_timer_loop_player.play()
	else:
		if _timer_loop_player.playing:
			_timer_loop_player.stop()

func start_frying() -> void:
	_frying_count += 1
	if not _frying_loop_player.playing:
		_frying_loop_player.play()

func stop_frying() -> void:
	_frying_count = maxi(_frying_count - 1, 0)
	if _frying_count == 0 and _frying_loop_player.playing:
		_frying_loop_player.stop()

func _play_sfx(key: String) -> void:
	var player: AudioStreamPlayer = _sfx_players.get(key)
	if player:
		player.play()
