# save_manager.gd
class_name SaveManager
extends Object

const SAVE_PATH = "user://rogue_meta_save.json"

static func save_progression(total_fragments: int, unlocked_nodes: Array) -> void:
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		var data = {
			"total_fragments": total_fragments,
			"unlocked_nodes": unlocked_nodes
		}
		var json_str = JSON.stringify(data)
		file.store_string(json_str)
		file.close()
		print("[SaveManager] Progreso guardado con éxito: ", data)

static func load_progression() -> Dictionary:
	var result = {
		"total_fragments": 0,
		"unlocked_nodes": []
	}
	if FileAccess.file_exists(SAVE_PATH):
		var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
		if file:
			var json_str = file.get_as_text()
			file.close()
			var json = JSON.new()
			var error = json.parse(json_str)
			if error == OK:
				var data = json.data
				if data is Dictionary:
					result["total_fragments"] = int(data.get("total_fragments", 0))
					result["unlocked_nodes"] = data.get("unlocked_nodes", [])
					print("[SaveManager] Progreso cargado con éxito: ", result)
					return result
	print("[SaveManager] No se encontró guardado previo. Usando valores por defecto.")
	return result
