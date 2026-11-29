class_name Customer
extends StaticBody3D

signal served(customer: Customer)
signal order_requested(customer: Customer, dish_name: String)

@export var dish_name: String = ""

@onready var label: Label3D = $Label3D

func _ready() -> void:
	update_label()
	order_requested.emit(self, dish_name)

func set_dish_name(new_dish: String) -> void:
	dish_name = new_dish
	update_label()

func update_label() -> void:
	if label:
		label.text = dish_name

func interact(player: CharacterBody3D) -> void:
	_try_serve(player)

func interact_action(player: CharacterBody3D) -> void:
	_try_serve(player)

func _try_serve(player: CharacterBody3D) -> void:
	var held: Node3D = player.held_item
	if held == null:
		return
	if _is_correct_food(held):
		player.drop_item().queue_free()
		served.emit(self)
		queue_free()

func _is_correct_food(food: Node3D) -> bool:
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

func move_to(target_pos: Vector3) -> void:
	var tween := create_tween()
	tween.tween_property(self, "global_position", target_pos, 1.5)

func leave() -> void:
	var col := get_node_or_null("CollisionShape3D")
	if col:
		col.set_deferred("disabled", true)
	var tween := create_tween()
	tween.tween_property(self, "global_position", global_position + Vector3(0.0, 0.0, -10.0), 1.0)
	tween.tween_callback(queue_free)
