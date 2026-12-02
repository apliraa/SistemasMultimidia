class_name RecipeManager
extends Control

@export var order_duration: float = 30.0
@export var slide_duration: float = 0.35
@export var card_size: Vector2 = Vector2(240.0, 88.0)

@onready var orders_container: VBoxContainer = $VBoxContainer
@onready var score_label: Label = $ScoreLabel

var active_orders: Dictionary = {}
var score: int = 0

func _ready() -> void:
	_update_score_label()

func _process(delta: float) -> void:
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

		if data["time_left"] <= 0.0:
			data["closing"] = true
			_remove_order(customer)
			customer.leave()

func _on_customer_order_requested(customer: Customer, dish_name: String) -> void:
	if active_orders.has(customer):
		return

	var wrapper := Control.new()
	wrapper.custom_minimum_size = card_size
	wrapper.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var card := ColorRect.new()
	card.size = card_size
	card.color = Color(0.87, 0.77, 0.62, 0.92)
	card.position = Vector2(-card_size.x - 24.0, 0.0)
	card.modulate.a = 0.0
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var label := Label.new()
	label.text = "nada" if dish_name.is_empty() else dish_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	customer.tree_exiting.connect(_on_customer_finished.bind(customer))

	var tween := create_tween().set_parallel(true)
	tween.tween_property(card, "position:x", 0.0, slide_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "modulate:a", 1.0, slide_duration)

func _on_customer_served(customer: Customer) -> void:
	if active_orders.has(customer):
		var data: Dictionary = active_orders[customer]
		var remaining_time: float = maxf(data["time_left"], 0.0)
		score += roundi(10.0 * remaining_time)
		_update_score_label()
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

func _on_customer_finished(customer: Customer) -> void:
	_remove_order(customer)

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
