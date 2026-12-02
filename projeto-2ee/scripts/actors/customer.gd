class_name Customer
extends StaticBody3D

signal served(customer: Customer)
signal order_requested(customer: Customer, dish_name: String)
signal order_failed(customer: Customer)
signal left(customer: Customer)

@export var dish_name: String = ""
@export var leave_offset: Vector3 = Vector3(0.0, 0.0, -10.0)

@onready var label: Label3D = $Label3D

var _model_instance: Node3D = null
var _move_tween: Tween = null
var _is_leaving: bool = false

func _ready() -> void:
	update_label()
	order_requested.emit(self, dish_name)

func set_model(model_scene: PackedScene, facing_yaw: float = 0.0) -> void:
	if model_scene == null:
		return
	if _model_instance and is_instance_valid(_model_instance):
		_model_instance.queue_free()
	var mesh := get_node_or_null("MeshInstance3D") as MeshInstance3D
	if mesh:
		mesh.visible = false
	var instance := model_scene.instantiate()
	if instance is Node3D:
		_model_instance = instance
		_model_instance.position = Vector3(0.0, -1.0, 0.0)
		_model_instance.rotation.y = facing_yaw
		add_child(_model_instance)

func set_dish_name(new_dish: String) -> void:
	dish_name = new_dish
	update_label()

func update_label() -> void:
	if label:
		label.text = dish_name

func serve() -> void:
	if _is_leaving:
		return
	_is_leaving = true
	if _move_tween and _move_tween.is_valid():
		_move_tween.kill()
	served.emit(self)
	queue_free()

func fail_order() -> void:
	if _is_leaving:
		return
	order_failed.emit(self)
	leave()

func is_correct_food(food: Node3D) -> bool:
	var ingredients: Array = []
	if food.has_method("get_ingredients"):
		ingredients = food.get_ingredients()
	elif "ingredients" in food:
		ingredients = food.ingredients
	elif "food_type" in food:
		ingredients = [food]
	else:
		return false

	return DishRecipes.matches_dish(dish_name, ingredients)

func move_to(target_pos: Vector3, duration: float = 1.5) -> void:
	if _is_leaving:
		return
	if _move_tween and _move_tween.is_valid():
		_move_tween.kill()
	_move_tween = create_tween()
	_move_tween.tween_property(self, "global_position", target_pos, duration)

func leave() -> void:
	if _is_leaving:
		return
	_is_leaving = true
	if _move_tween and _move_tween.is_valid():
		_move_tween.kill()
	left.emit(self)
	var col := get_node_or_null("CollisionShape3D")
	if col:
		col.set_deferred("disabled", true)
	_move_tween = create_tween()
	_move_tween.tween_property(self, "global_position", global_position + leave_offset, 1.0)
	_move_tween.tween_callback(queue_free)
