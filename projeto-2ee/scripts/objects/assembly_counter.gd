class_name AssemblyCounter
extends Counter

func interact(player: CharacterBody3D) -> void:
	var held: Node3D = player.held_item

	if current_item == null:
		if held and held.has_method("is_plate") and held.is_plate():
			place_item(player.drop_item())
		return

	if held == null:
		player.hold_item(take_item())
		return

	if not (current_item.has_method("is_plate") and current_item.is_plate()):
		return
	if held.has_method("is_plate") and held.is_plate():
		return

	if held is FoodItem and DishRecipes.is_ingredient_ready_for_dish(held):
		current_item.add_ingredient(held)
		player.drop_item().queue_free()
		SoundManager.play_drop_item()
