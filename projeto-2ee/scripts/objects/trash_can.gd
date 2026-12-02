class_name TrashCan
extends StaticBody3D

func interact(player: CharacterBody3D) -> void:
	if player.held_item == null:
		return

	var item: Node3D = player.drop_item()
	if item:
		item.queue_free()
		SoundManager.play_drop_item()
