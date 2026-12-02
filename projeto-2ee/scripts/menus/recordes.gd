extends Control

@onready var records_list: VBoxContainer = $PanelContainer/MarginContainer/VBoxContainer/RecordsList

func _ready() -> void:
	if Record_Manager.has_signal("records_updated"):
		Record_Manager.records_updated.connect(_on_records_updated)
	visibility_changed.connect(_on_visibility_changed)
	_refresh_records()

func _on_records_updated(_records: Array[Dictionary]) -> void:
	_refresh_records()

func _on_visibility_changed() -> void:
	if visible:
		_refresh_records()

func _refresh_records() -> void:
	if records_list == null:
		return

	for child in records_list.get_children():
		child.queue_free()

	var top_records := Record_Manager.get_top_records(10)
	if top_records.is_empty():
		var empty_label := Label.new()
		empty_label.text = "Nenhum recorde registrado ainda."
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		records_list.add_child(empty_label)
		return

	for i in range(top_records.size()):
		var entry: Dictionary = top_records[i]
		var rank := i + 1
		var player_name := str(entry.get("name", "AAAAA"))
		var player_score := int(entry.get("score", 0))
		var play_time := float(entry.get("time", 0.0))

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)

		var rank_label := Label.new()
		rank_label.text = "%2d." % rank
		rank_label.custom_minimum_size = Vector2(36.0, 0.0)

		var name_label := Label.new()
		name_label.text = player_name
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.clip_text = true

		var score_label := Label.new()
		score_label.text = "%d pts" % player_score
		score_label.custom_minimum_size = Vector2(96.0, 0.0)
		score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

		var time_label := Label.new()
		time_label.text = "Tempo na cozinha: %s" % Record_Manager.format_time(play_time)
		time_label.custom_minimum_size = Vector2(180.0, 0.0)
		time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

		row.add_child(rank_label)
		row.add_child(name_label)
		row.add_child(score_label)
		row.add_child(time_label)
		records_list.add_child(row)
