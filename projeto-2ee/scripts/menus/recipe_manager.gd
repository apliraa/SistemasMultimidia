class_name RecipeManager
extends Control

const STAR_ICON_SCRIPT := preload("res://scripts/menus/star_icon.gd")
const MAX_STARS: int = 5
const STAR_RECOVERY_POINTS: int = 100
const CARD_COLOR_DEFAULT := Color(0.87, 0.77, 0.62, 0.92)
const CARD_COLOR_MATCH := Color(0.96, 0.92, 0.58, 0.98)

@export var order_duration: float = 105.0
@export var slide_duration: float = 0.35
@export var card_size: Vector2 = Vector2(256.0, 112.0)

@onready var orders_container: VBoxContainer = $VBoxContainer
@onready var score_label: Label = $ScoreLabel
@onready var stars_container: HBoxContainer = $RatingContainer/StarsContainer

var active_orders: Dictionary = {}
var score: int = 0
var completed_orders: int = 0
var _star_nodes: Array[Control] = []
var _player: Node = null
var _fallback_stars: int = MAX_STARS

func _ready() -> void:
	_update_score_label()
	_setup_stars_ui()
	_connect_player()

func _exit_tree() -> void:
	SoundManager.set_timer_warning(false)

func _process(delta: float) -> void:
	var held_plate: Node3D = _get_held_plate()
	var has_urgent_order := false
	for customer in active_orders.keys():
		if not is_instance_valid(customer):
			_remove_order(customer)
			continue

		var data: Dictionary = active_orders[customer]
		if data["closing"]:
			continue

		data["time_left"] -= delta
		var bar: ProgressBar = data["bar"]
		bar.value = maxf(data["time_left"], 0.0)

		var is_match: bool = held_plate != null and customer.is_correct_food(held_plate)
		customer.set_highlighted(is_match)
		var card: ColorRect = data["card"]
		if is_instance_valid(card):
			card.color = CARD_COLOR_MATCH if is_match else CARD_COLOR_DEFAULT

		if data["time_left"] <= 0.0:
			data["closing"] = true
			_remove_order(customer)
			customer.leave()
		elif bar.max_value > 0.0 and (data["time_left"] / bar.max_value) <= 0.15:
			has_urgent_order = true

	SoundManager.set_timer_warning(has_urgent_order)

func _get_held_plate() -> Node3D:
	var player := _get_player()
	if player and "held_item" in player and is_instance_valid(player.held_item):
		var item: Node3D = player.held_item
		if item.has_method("is_plate") and item.is_plate():
			return item
	return null

func _on_customer_order_requested(customer: Customer, dish_name: String) -> void:
	if active_orders.has(customer):
		return

	var wrapper := Control.new()
	wrapper.custom_minimum_size = card_size
	wrapper.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var card := ColorRect.new()
	card.size = card_size
	card.color = CARD_COLOR_DEFAULT
	card.position = Vector2(-card_size.x - 24.0, 0.0)
	card.modulate.a = 0.0
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var accent := ColorRect.new()
	accent.color = customer.order_color
	accent.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	accent.offset_right = 8.0
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(accent)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 8)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 4)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if customer.order_number > 0:
		var header := HBoxContainer.new()
		header.add_theme_constant_override("separation", 8)
		header.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var badge_panel := PanelContainer.new()
		badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var badge_style := StyleBoxFlat.new()
		badge_style.bg_color = customer.order_color
		badge_style.set_corner_radius_all(4)
		badge_style.content_margin_left = 6.0
		badge_style.content_margin_right = 6.0
		badge_style.content_margin_top = 1.0
		badge_style.content_margin_bottom = 1.0
		badge_panel.add_theme_stylebox_override("panel", badge_style)

		var badge_label := Label.new()
		badge_label.text = "#%d" % customer.order_number
		badge_label.add_theme_font_size_override("font_size", 13)
		badge_label.add_theme_color_override("font_color", Color.WHITE)
		badge_panel.add_child(badge_label)
		header.add_child(badge_panel)

		if customer.queue_index >= 0:
			var queue_label := Label.new()
			queue_label.text = "Fila %d" % (customer.queue_index + 1)
			queue_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			queue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			queue_label.add_theme_font_size_override("font_size", 13)
			queue_label.add_theme_color_override("font_color", Color(0.25, 0.18, 0.12, 0.9))
			header.add_child(queue_label)

		content.add_child(header)

	var label := Label.new()
	label.text = "nada" if dish_name.is_empty() else dish_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color(0.15, 0.1, 0.06, 1.0))

	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = order_duration
	bar.value = order_duration
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0.0, 14.0)

	content.add_child(label)
	content.add_child(bar)
	margin.add_child(content)
	card.add_child(margin)
	wrapper.add_child(card)
	orders_container.add_child(wrapper)

	active_orders[customer] = {
		"wrapper": wrapper,
		"card": card,
		"bar": bar,
		"time_left": order_duration,
		"closing": false
	}

	customer.served.connect(_on_customer_served)
	customer.order_failed.connect(_on_customer_order_failed)
	customer.left.connect(_on_customer_left)
	customer.tree_exiting.connect(_on_customer_finished.bind(customer))
	SoundManager.play_new_order()

	var tween := create_tween().set_parallel(true)
	tween.tween_property(card, "position:x", 0.0, slide_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "modulate:a", 1.0, slide_duration)

func _on_customer_served(customer: Customer) -> void:
	SoundManager.play_order_ready()
	completed_orders += 1
	if active_orders.has(customer):
		var data: Dictionary = active_orders[customer]
		var remaining_time: float = maxf(data["time_left"], 0.0)
		var earned_points := roundi(10.0 * remaining_time)
		score += earned_points
		_update_score_label()
		if earned_points >= STAR_RECOVERY_POINTS:
			_gain_player_star()
	_remove_order(customer)

func _on_customer_order_failed(customer: Customer) -> void:
	if active_orders.has(customer):
		var data: Dictionary = active_orders[customer]
		data["time_left"] = 0.0
		data["closing"] = true
		var bar: ProgressBar = data["bar"]
		if is_instance_valid(bar):
			bar.value = 0.0
	_remove_order(customer)

func _on_customer_left(customer: Customer) -> void:
	SoundManager.play_order_lost()
	_lose_player_star()
	_remove_order(customer)

func _on_customer_finished(customer: Customer) -> void:
	_remove_order(customer)

func _setup_stars_ui() -> void:
	if stars_container == null:
		return
	for child in stars_container.get_children():
		child.queue_free()
	_star_nodes.clear()
	for i in range(MAX_STARS):
		var star := Control.new()
		star.set_script(STAR_ICON_SCRIPT)
		star.custom_minimum_size = Vector2(24.0, 24.0)
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stars_container.add_child(star)
		_star_nodes.append(star)
	_update_stars_display(MAX_STARS)

func _connect_player() -> void:
	var player := _get_player()
	if player:
		if not player.stars_changed.is_connected(_update_stars_display):
			player.stars_changed.connect(_update_stars_display)
		_update_stars_display(player.stars)
	else:
		_update_stars_display(_fallback_stars)

func _get_player() -> Node:
	if is_instance_valid(_player):
		return _player
	_player = get_tree().get_first_node_in_group("player")
	return _player

func _lose_player_star() -> void:
	var player := _get_player()
	if player and player.has_method("lose_star"):
		if not player.stars_changed.is_connected(_update_stars_display):
			player.stars_changed.connect(_update_stars_display)
		player.lose_star()
	else:
		_fallback_stars = clampi(_fallback_stars - 1, 0, MAX_STARS)
		_update_stars_display(_fallback_stars)

func _gain_player_star() -> void:
	var player := _get_player()
	if player and player.has_method("gain_star"):
		if not player.stars_changed.is_connected(_update_stars_display):
			player.stars_changed.connect(_update_stars_display)
		player.gain_star()
	else:
		_fallback_stars = clampi(_fallback_stars + 1, 0, MAX_STARS)
		_update_stars_display(_fallback_stars)

func _update_stars_display(current_stars: int, _max_stars: int = MAX_STARS) -> void:
	for i in range(_star_nodes.size()):
		if is_instance_valid(_star_nodes[i]):
			_star_nodes[i].set("filled", i < current_stars)

func _update_score_label() -> void:
	if score_label:
		score_label.text = "Pontuação: %d" % score

func _remove_order(customer: Customer) -> void:
	if not active_orders.has(customer):
		return

	var data: Dictionary = active_orders[customer]
	active_orders.erase(customer)

	var wrapper: Control = data["wrapper"]
	var card: ColorRect = data["card"]
	if not is_instance_valid(wrapper):
		return

	if is_instance_valid(card):
		var tween := create_tween().set_parallel(true)
		tween.tween_property(card, "position:x", -card_size.x - 24.0, slide_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.tween_property(card, "modulate:a", 0.0, slide_duration)
		tween.chain().tween_callback(wrapper.queue_free)
	else:
		wrapper.queue_free()
