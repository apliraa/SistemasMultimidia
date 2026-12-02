extends Node

const SAVE_PATH: String = "user://records.json"

func save_records(records: Array[Dictionary]) -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Erro ao salvar recordes em %s (código %d)" % [SAVE_PATH, FileAccess.get_open_error()])
		return
	file.store_string(JSON.stringify(records, "\t"))

func load_records() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not FileAccess.file_exists(SAVE_PATH):
		return result

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("Erro ao carregar recordes de %s (código %d)" % [SAVE_PATH, FileAccess.get_open_error()])
		return result

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Array:
		for entry in parsed:
			if entry is Dictionary:
				result.append({
					"name": str(entry.get("name", "AAAAA")),
					"score": int(entry.get("score", 0)),
					"time": float(entry.get("time", 0.0)),
					"orders": int(entry.get("orders", 0))
				})
	return result
