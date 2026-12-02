extends Node

signal records_updated(records: Array[Dictionary])

var records: Array[Dictionary] = []

func _ready() -> void:
	records = SaveManager.load_records()
	_sort_records()

func register_score(player_name: String = "", score: int = 0, play_time: float = 0.0, orders_count: int = 0) -> void:
	var clean_name := player_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "AAAAA"

	records.append({
		"name": clean_name,
		"score": score,
		"time": play_time,
		"orders": orders_count
	})
	_sort_records()
	SaveManager.save_records(records)
	records_updated.emit(records)

func get_records() -> Array[Dictionary]:
	return records

func get_top_records(limit: int = 10) -> Array[Dictionary]:
	return records.slice(0, mini(limit, records.size()))

static func format_time(seconds: float) -> String:
	var total_secs := maxi(int(seconds), 0)
	var mins := total_secs / 60
	var secs := total_secs % 60
	return "%02d:%02d" % [mins, secs]

func _sort_records() -> void:
	records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("score", 0)) > int(b.get("score", 0))
	)
