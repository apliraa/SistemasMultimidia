class_name FoodItem
extends StaticBody3D

@export var food_type: String = ""
@export var is_cut: bool = false
@export var is_cooked: bool = false
@export var last_state: String = "raw"

var ingredients: Array[Dictionary] = []
var _model_instance: Node3D = null
var _stack_height: float = 0.04

func _ready() -> void:
	if is_cooked:
		last_state = "cooked"
	elif is_cut:
		last_state = "cut"
	_update_model()

func set_food_type(new_type: String) -> void:
	food_type = new_type
	_update_model()

func get_state_string() -> String:
	if is_cut and is_cooked:
		return "cut_cooked"
	if is_cooked:
		return "cooked"
	if is_cut:
		return "cut"
	return "raw"

func interact(player: CharacterBody3D) -> void:
	if player.held_item == null:
		player.hold_item(self)

func set_held(held: bool) -> void:
	var col = get_node_or_null("CollisionShape3D")
	if col:
		col.set_deferred("disabled", held)
	collision_layer = 0 if held else 1
	collision_mask = 0 if held else 1

func cut() -> void:
	if not is_cut:
		is_cut = true
		last_state = "cut"
		if not _update_model():
			scale = Vector3(1.0, 0.4, 1.0)

func cook() -> void:
	if not is_cooked:
		is_cooked = true
		last_state = "cooked"
		if not _update_model():
			var mesh: MeshInstance3D = get_node_or_null("MeshInstance3D")
			if mesh and mesh.material_override:
				var mat = mesh.material_override.duplicate()
				mat.albedo_color = Color(0.4, 0.2, 0.08)
				mesh.material_override = mat

func is_plate() -> bool:
	return food_type == "prato"

func get_ingredients() -> Array:
	return ingredients

func add_ingredient(item: FoodItem) -> void:
	if not is_plate() or item == null:
		return

	ingredients.append({
		"type": item.food_type,
		"state": item.get_state_string()
	})

	var model_path := _get_stacked_model_path(item)
	if model_path.is_empty():
		return

	var packed := load(model_path) as PackedScene
	if packed == null:
		return

	var instance := packed.instantiate()
	if instance is Node3D:
		instance.position = Vector3(0.0, _stack_height, 0.0)
		add_child(instance)
		_stack_height += _get_layer_height(item.food_type)

func _get_stacked_model_path(item: FoodItem) -> String:
	if item.food_type == "pao":
		if ingredients.size() == 1:
			return "res://assets/assets-cenário/hamburgueria/itens/pao_base.glb"
		return "res://assets/assets-cenário/hamburgueria/itens/pao_topo.glb"
	return GameManager.resolve_food_model_path(item.food_type, item.last_state, item.is_cut, item.is_cooked)

func _get_layer_height(type_name: String) -> float:
	match type_name:
		"pao":
			return 0.05
		"carne", "ovo":
			return 0.045
		_:
			return 0.035

func _update_model() -> bool:
	var model_path := GameManager.resolve_food_model_path(food_type, last_state, is_cut, is_cooked)
	if model_path.is_empty():
		return false

	var packed := load(model_path) as PackedScene
	if packed == null:
		return false

	if _model_instance and is_instance_valid(_model_instance):
		_model_instance.queue_free()

	var mesh := get_node_or_null("MeshInstance3D") as MeshInstance3D
	if mesh:
		mesh.visible = false

	var instance := packed.instantiate()
	if instance is Node3D:
		_model_instance = instance
		add_child(_model_instance)
		return true
	return false
