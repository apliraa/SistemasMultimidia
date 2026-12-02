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

	var top_records := Record_Manager.get_top_records(6)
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
		var orders_count := int(entry.get("orders", 0))
		var play_time := float(entry.get("time", 0.0))

		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 1)

		var top_line := HBoxContainer.new()
		top_line.add_theme_constant_override("separation", 6)

		var rank_label := Label.new()
		rank_label.text = "%d." % rank
		rank_label.custom_minimum_size = Vector2(24.0, 0.0)
		rank_label.add_theme_font_size_override("font_size", 14)

		var name_label := Label.new()
		name_label.text = player_name
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.clip_text = true
		name_label.add_theme_font_size_override("font_size", 14)

		var score_label := Label.new()
		score_label.text = "%d pts" % player_score
		score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		score_label.add_theme_font_size_override("font_size", 14)

		top_line.add_child(rank_label)
		top_line.add_child(name_label)
		top_line.add_child(score_label)

		var sub_label := Label.new()
		sub_label.text = "    %d pedidos • Tempo: %s" % [orders_count, Record_Manager.format_time(play_time)]
		sub_label.add_theme_font_size_override("font_size", 11)
		sub_label.add_theme_color_override("font_color", Color(0.36, 0.24, 0.14, 0.9))

		row.add_child(top_line)
		row.add_child(sub_label)
		records_list.add_child(row)
