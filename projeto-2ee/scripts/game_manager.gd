class_name GameManager
extends Node

const FOOD_MODEL_PATHS := {
	"tomate": {
		"raw": "res://assets/assets-cenário/hamburgueria/itens/tomate.glb",
		"cut": "res://assets/assets-cenário/hamburgueria/itens/tomate_cortado.glb"
	},
	"alface": {
		"raw": "res://assets/assets-cenário/hamburgueria/itens/alface.glb",
		"cut": "res://assets/assets-cenário/hamburgueria/itens/alface_cortada.glb"
	},
	"picles": {
		"raw": "res://assets/assets-cenário/hamburgueria/itens/picles.glb",
		"cut": "res://assets/assets-cenário/hamburgueria/itens/picles_cortado.glb"
	},
	"ovo": {
		"raw": "res://assets/assets-cenário/hamburgueria/itens/ovo.glb",
		"cooked": "res://assets/assets-cenário/hamburgueria/itens/ovo_frito.glb"
	},
	"bacon": {
		"raw": "res://assets/assets-cenário/hamburgueria/itens/bacon_cru.glb",
		"cooked": "res://assets/assets-cenário/hamburgueria/itens/bacon_frito.glb"
	},
	"carne": {
		"raw": "res://assets/assets-cenário/hamburgueria/itens/hamburguer_cru.glb",
		"cooked": "res://assets/assets-cenário/hamburgueria/itens/hamburguer_pronto.glb"
	},
	"pao": {
		"raw": "res://assets/assets-cenário/hamburgueria/itens/pao.glb"
	},
	"prato": {
		"raw": "res://assets/assets-cenário/hamburgueria/itens/prato.glb"
	}
}

const DIFFICULTY_SETTINGS := {
	"facil": {
		"spawn_interval": 30.0,
		"order_duration": 105.0
	},
	"medio": {
		"spawn_interval": 21.0,
		"order_duration": 75.0
	},
	"dificil": {
		"spawn_interval": 13.5,
		"order_duration": 54.0
	}
}

@export var customer_scene: PackedScene = preload("res://scenes/actors/customer.tscn")
@export var customer_models: Array[PackedScene] = [
	preload("res://assets/assets-personagens/ClienteMulher.glb"),
	preload("res://assets/assets-personagens/ClienteBone.glb"),
	preload("res://assets/assets-personagens/ClienteSenhor.glb")
]
@export var recipe_manager: RecipeManager
@export var spot_nodes: Array[Node3D] = []
@export var spawn_interval: float = 30.0
@export var spawn_offset_z: float = 10.0
@export var spawn_move_duration: float = 2.5
@export var row_spacing: float = 1.5
@export var queue_direction_z: float = -1.0
@export var customer_y_offset: float = 0.99
@export var max_per_column: int = 5
@export var dish_order_list: Array[String] = []

var active_customers: Array[Customer] = []
var column_queues = [[], [], []]
var customer_to_column: Dictionary = {}

var spot_base_positions: Array[Vector3] = [
	Vector3(4.5, 1.5, -2.5),
	Vector3(6.0, 1.5, -2.5),
	Vector3(7.5, 1.5, -2.5)
]

const FIRST_SPAWN_DELAY: float = 5.0
const GAME_OVER_SCENE: PackedScene = preload("res://scenes/menus/game_over.tscn")
const ORDER_COLORS := [
	Color(0.18, 0.56, 0.96, 1.0), # Azul
	Color(0.95, 0.48, 0.14, 1.0), # Laranja
	Color(0.62, 0.32, 0.92, 1.0), # Roxo
	Color(0.12, 0.74, 0.62, 1.0), # Verde-água
	Color(0.92, 0.24, 0.56, 1.0), # Magenta
	Color(0.92, 0.76, 0.14, 1.0), # Dourado
]

var spawn_timer: float = 0.0
var _has_spawned_first: bool = false
var elapsed_time: float = 0.0
var _is_game_over: bool = false
var current_order_index: int = 0
var current_difficulty: String = "facil"
var _model_bag: Array[int] = []
var _last_model_index: int = -1
var _next_order_number: int = 1

func _ready() -> void:
	SoundManager.play_gameplay_music()
	if not spot_nodes.is_empty():
		spot_base_positions.clear()
		column_queues.clear()
		for spot in spot_nodes:
			if spot:
				spot_base_positions.append(spot.global_position + Vector3(0.0, customer_y_offset, 0.0))
				column_queues.append([])
	_update_difficulty()
	call_deferred("_connect_player_stars")

func _process(delta: float) -> void:
	if _is_game_over:
		return
	elapsed_time += delta
	_update_difficulty()
	var target_interval := spawn_interval if _has_spawned_first else FIRST_SPAWN_DELAY
	spawn_timer += delta
	if spawn_timer >= target_interval:
		spawn_timer = 0.0
		_has_spawned_first = true
		spawn_customer()

func _connect_player_stars() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_signal("stars_changed"):
		if not player.stars_changed.is_connected(_on_player_stars_changed):
			player.stars_changed.connect(_on_player_stars_changed)
		if "stars" in player and int(player.stars) <= 0:
			trigger_game_over()

func _on_player_stars_changed(current_stars: int, _max_stars: int) -> void:
	if current_stars <= 0:
		trigger_game_over()

func trigger_game_over() -> void:
	if _is_game_over:
		return
	_is_game_over = true
	SoundManager.stop_all_music()
	SoundManager.play_order_lost()

	var pause_menu := get_parent().get_node_or_null("PauseMenu")
	if pause_menu:
		pause_menu.hide()
		pause_menu.process_mode = Node.PROCESS_MODE_DISABLED

	var game_over := GAME_OVER_SCENE.instantiate()
	get_parent().add_child(game_over)
	if game_over.has_method("setup"):
		game_over.setup(_get_current_score(), elapsed_time, _get_completed_orders())

	get_tree().paused = true

func _get_current_score() -> int:
	var manager := _get_recipe_manager()
	return manager.score if manager else 0

func _get_completed_orders() -> int:
	var manager := _get_recipe_manager()
	return manager.completed_orders if manager else 0

func _update_difficulty() -> void:
	var score := _get_current_score()
	var next_diff := "facil"
	if score >= 50000:
		next_diff = "dificil"
	elif score >= 30000:
		next_diff = "medio"

	current_difficulty = next_diff
	var cfg: Dictionary = DIFFICULTY_SETTINGS[current_difficulty]
	spawn_interval = cfg["spawn_interval"]
	var manager := _get_recipe_manager()
	if manager:
		manager.order_duration = cfg["order_duration"]

func _get_filling_bounds() -> Vector2i:
	var score := _get_current_score()
	if score >= 50000:
		return Vector2i(3, 5)
	if score >= 30000:
		return Vector2i(2, 4)
	if score >= 10000:
		return Vector2i(2, 3)
	return Vector2i(1, 2)

func get_available_column() -> int:
	if column_queues.is_empty():
		return -1
	_clean_column(0)
	var min_len = column_queues[0].size()
	var min_idx = 0
	for i in range(1, column_queues.size()):
		_clean_column(i)
		if column_queues[i].size() < min_len:
			min_len = column_queues[i].size()
			min_idx = i
	if min_len >= max_per_column:
		return -1
	return min_idx

func get_front_customer(col: int) -> Customer:
	if col < 0 or col >= column_queues.size():
		return null
	_clean_column(col)
	if column_queues[col].is_empty():
		return null
	return column_queues[col][0]

func get_spot_position(col: int, row: int) -> Vector3:
	var base_pos = spot_base_positions[col]
	return Vector3(base_pos.x, base_pos.y, base_pos.z + (row * row_spacing * queue_direction_z))

func spawn_customer() -> void:
	var column = get_available_column()
	if column == -1:
		return
	var row = column_queues[column].size()
	var target_pos = get_spot_position(column, row)
	var spawn_pos = Vector3(target_pos.x, target_pos.y, target_pos.z + (spawn_offset_z * queue_direction_z))

	var customer: Customer = customer_scene.instantiate()
	customer.leave_offset = Vector3(0.0, 0.0, spawn_offset_z * queue_direction_z)
	var chosen_model := _pick_next_model()
	if chosen_model:
		var facing_yaw := PI if queue_direction_z > 0.0 else 0.0
		customer.set_model(chosen_model, facing_yaw)
	var dish: String = ""
	if not dish_order_list.is_empty():
		dish = dish_order_list[current_order_index]
		current_order_index = (current_order_index + 1) % dish_order_list.size()
	else:
		var bounds := _get_filling_bounds()
		dish = DishRecipes.generate_random_sandwich(bounds.x, bounds.y)
	customer.set_dish_name(dish)
	var order_num := _next_order_number
	_next_order_number += 1
	var order_color: Color = ORDER_COLORS[(order_num - 1) % ORDER_COLORS.size()]
	customer.set_order_identity(order_num, order_color, column, row)

	var manager := _get_recipe_manager()
	if manager:
		customer.order_requested.connect(manager._on_customer_order_requested)

	column_queues[column].append(customer)
	customer_to_column[customer] = column
	active_customers.append(customer)

	get_parent().add_child(customer)
	customer.global_position = spawn_pos
	customer.move_to(target_pos, spawn_move_duration)

	customer.served.connect(_on_customer_served)
	customer.order_failed.connect(_on_customer_order_failed)
	customer.left.connect(_on_customer_left)
	customer.tree_exiting.connect(_on_customer_exiting.bind(customer))

func _pick_next_model() -> PackedScene:
	if customer_models.is_empty():
		return null
	if customer_models.size() == 1:
		return customer_models[0]

	if _model_bag.is_empty():
		for i in range(customer_models.size()):
			_model_bag.append(i)
		_model_bag.shuffle()
		# Avoid repeating the same model back-to-back across bag refills.
		if _model_bag[0] == _last_model_index:
			var swap_idx := randi_range(1, _model_bag.size() - 1)
			var tmp := _model_bag[0]
			_model_bag[0] = _model_bag[swap_idx]
			_model_bag[swap_idx] = tmp

	var model_idx: int = _model_bag.pop_front()
	_last_model_index = model_idx
	return customer_models[model_idx]

func _remove_customer(customer: Customer) -> void:
	if not active_customers.has(customer):
		return
	active_customers.erase(customer)
	if not customer_to_column.has(customer):
		return
	var col = customer_to_column[customer]
	customer_to_column.erase(customer)
	var idx = column_queues[col].find(customer)
	if idx != -1:
		column_queues[col].remove_at(idx)
		_update_column_positions(col)

func _clean_column(col: int) -> void:
	var queue: Array = column_queues[col]
	for i in range(queue.size() - 1, -1, -1):
		var cust: Variant = queue[i]
		if not is_instance_valid(cust):
			queue.remove_at(i)
			active_customers.erase(cust)
			customer_to_column.erase(cust)

func _update_column_positions(col: int) -> void:
	_clean_column(col)
	for i in range(column_queues[col].size()):
		var cust: Customer = column_queues[col][i]
		cust.set_queue_position(i)
		var new_target = get_spot_position(col, i)
		cust.move_to(new_target)

func _on_customer_served(customer: Customer) -> void:
	_remove_customer(customer)

func _on_customer_order_failed(_customer: Customer) -> void:
	var target_interval := spawn_interval if _has_spawned_first else FIRST_SPAWN_DELAY
	spawn_timer = maxf(spawn_timer, maxf(target_interval - 5.0, 0.0))

func _on_customer_left(customer: Customer) -> void:
	_remove_customer(customer)

func _on_customer_exiting(customer: Customer) -> void:
	_remove_customer(customer)

func _get_recipe_manager() -> RecipeManager:
	if recipe_manager:
		return recipe_manager
	return get_parent().get_node_or_null("RecipeManager")

func end_game(player_name: String = "") -> void:
	var final_score: int = _get_current_score()
	Record_Manager.register_score(player_name, final_score, elapsed_time, _get_completed_orders())

static func resolve_food_model_path(food_type: String, last_state: String, is_cut: bool, is_cooked: bool) -> String:
	if not FOOD_MODEL_PATHS.has(food_type):
		return ""

	var states: Dictionary = FOOD_MODEL_PATHS[food_type]
	if is_cut and is_cooked and states.has("cut_cooked"):
		return states["cut_cooked"]
	if not last_state.is_empty() and states.has(last_state):
		return states[last_state]
	if is_cut and states.has("cut"):
		return states["cut"]
	if is_cooked and states.has("cooked"):
		return states["cooked"]
	return states.get("raw", "")
