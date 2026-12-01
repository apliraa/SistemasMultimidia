extends Control

@onready var window_mode_option: OptionButton = $"Opções/OptionButton"
@onready var shader_check: CheckButton = $"Opções/CheckButton"

func _ready() -> void:
	window_mode_option.item_selected.connect(_on_window_mode_selected)
	shader_check.button_pressed = ShaderGlobal.get_node("CanvasLayer").visible
	shader_check.toggled.connect(_on_check_button_toggled)
	_sync_initial_mode()

func _sync_initial_mode() -> void:
	match DisplayServer.window_get_mode():
		DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
			window_mode_option.select(0)
		DisplayServer.WINDOW_MODE_WINDOWED:
			window_mode_option.select(1)
		DisplayServer.WINDOW_MODE_FULLSCREEN:
			window_mode_option.select(2)

func _on_window_mode_selected(index: int) -> void:
	match index:
		0:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		1:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		2:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _on_check_button_toggled(toggled_on: bool) -> void:
	ShaderGlobal.get_node("CanvasLayer").visible = toggled_on
