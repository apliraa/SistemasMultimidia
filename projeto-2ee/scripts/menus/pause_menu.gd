extends Control

@onready var retomar_button: Button = $CenterContainer/VBoxContainer/Retomar

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		toggle_pause()
		get_viewport().set_input_as_handled()

func toggle_pause() -> void:
	var should_pause := not get_tree().paused
	get_tree().paused = should_pause
	visible = should_pause
	SoundManager.set_gameplay_muffled(should_pause)
	if should_pause and retomar_button:
		retomar_button.grab_focus()

func _on_retomar_pressed() -> void:
	get_tree().paused = false
	SoundManager.set_gameplay_muffled(false)
	hide()

func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	SoundManager.set_gameplay_muffled(false)
	get_tree().change_scene_to_file("res://scenes/menus/Menu3D.tscn")

func _on_sair_pressed() -> void:
	get_tree().quit()
