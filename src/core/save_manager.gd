class_name SaveManager
extends RefCounted

const DEFAULT_SAVE_PATH: String = "user://savegame.json"

static func has_save(path: String = DEFAULT_SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)

static func save_game(state: GameState, path: String = DEFAULT_SAVE_PATH) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	var json_str := JSON.stringify(state.to_dict(), "\t")
	file.store_string(json_str)
	file.close()
	return true

static func load_game(path: String = DEFAULT_SAVE_PATH) -> GameState:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var content := file.get_as_text()
	file.close()

	var parsed = JSON.parse_string(content)
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	return GameState.from_dict(parsed)

static func delete_save(path: String = DEFAULT_SAVE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
