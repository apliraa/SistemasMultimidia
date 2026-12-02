extends CanvasLayer

@onready var name_input: LineEdit = $Root/CenterContainer/VBoxContainer/StatsRow/NameInput
@onready var score_label: Label = $Root/CenterContainer/VBoxContainer/StatsRow/ScoreLabel
@onready var time_label: Label = $Root/CenterContainer/VBoxContainer/StatsRow/TimeLabel
@onready var menu_button: Button = $Root/CenterContainer/VBoxContainer/ButtonsRow/MenuButton

var _final_score: int = 0
var _play_time: float = 0.0
var _saved: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if name_input:
		name_input.grab_focus()

func setup(final_score: int, play_time: float) -> void:
	_final_score = final_score
	_play_time = play_time
	_saved = false
	if score_label:
		score_label.text = "Score: %d" % _final_score
	if time_label:
		time_label.text = "Tempo na cozinha: %s" % Record_Manager.format_time(_play_time)
	if name_input:
		name_input.grab_focus()

func _save_record() -> void:
	if _saved:
		return
	_saved = true
	var player_name := name_input.text if name_input else ""
	Record_Manager.register_score(player_name, _final_score, _play_time)

func _on_name_input_text_submitted(_new_text: String) -> void:
	_save_record()
	if menu_button:
		menu_button.grab_focus()

func _on_menu_button_pressed() -> void:
	_save_record()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menus/Menu3D.tscn")

func _on_restart_button_pressed() -> void:
	_save_record()
	get_tree().paused = false
	get_tree().reload_current_scene()
