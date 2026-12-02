class_name Crate
extends StaticBody3D

@export var item_scene: PackedScene
@export var food_type: String = ""

func interact(player: CharacterBody3D) -> void:
	if player.held_item == null and item_scene:
		var item: Node3D = item_scene.instantiate()
		if item.has_method("set_food_type"):
			item.set_food_type(food_type)
		elif "food_type" in item:
			item.food_type = food_type
		player.hold_item(item)
