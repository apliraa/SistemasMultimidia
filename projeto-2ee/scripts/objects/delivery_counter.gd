class_name DeliveryCounter
extends StaticBody3D

@export var queue_index: int = 0
@export var game_manager: GameManager

func interact(player: CharacterBody3D) -> void:
	var held: Node3D = player.held_item
	if held == null:
		return
	if not (held.has_method("is_plate") and held.is_plate()):
		return

	var gm := _get_game_manager()
	if gm == null:
		return

	var customer := gm.get_front_customer(queue_index)
	if customer == null:
		return

	var is_correct := customer.is_correct_food(held)
	player.drop_item().queue_free()

	if is_correct:
		customer.serve()
	else:
		customer.fail_order()

func _get_game_manager() -> GameManager:
	if game_manager:
		return game_manager
	return get_tree().current_scene.get_node_or_null("GameManager")
