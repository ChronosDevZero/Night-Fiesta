extends RefCounted
class_name AssetLibrary

# Unique filename+extension → res:// path. Add a row when you add a file.
const _paths_by_file_name: Dictionary[StringName, String] = {
	&"intro.dialogue": "res://dialogue/intro.dialogue",
	&"pepper_intake.dialogue": "res://dialogue/pepper_intake.dialogue",
	&"pepper_medium.dialogue": "res://dialogue/pepper_medium.dialogue",
	&"pepper_conclude.dialogue": "res://dialogue/pepper_conclude.dialogue",
	&"michael_intake.dialogue": "res://dialogue/michael_intake.dialogue",
	&"michael_medium.dialogue": "res://dialogue/michael_medium.dialogue",
	&"michael_conclude.dialogue": "res://dialogue/michael_conclude.dialogue",
	&"mary_intake.dialogue": "res://dialogue/mary_intake.dialogue",
	&"mary_medium.dialogue": "res://dialogue/mary_medium.dialogue",
	&"mary_conclude.dialogue": "res://dialogue/mary_conclude.dialogue",
	&"constance_intake.dialogue": "res://dialogue/constance_intake.dialogue",
	&"constance_medium.dialogue": "res://dialogue/constance_medium.dialogue",
	&"constance_conclude.dialogue": "res://dialogue/constance_conclude.dialogue",
	&"randy_intake.dialogue": "res://dialogue/randy_intake.dialogue",
	&"randy_medium.dialogue": "res://dialogue/randy_medium.dialogue",
	&"randy_conclude.dialogue": "res://dialogue/randy_conclude.dialogue",
	&"line_bg.png": "res://assets/backgrounds/line_bg.png",
	&"tent_bg.png": "res://assets/backgrounds/tent_bg.png",
	&"pepper_wilde.png": "res://assets/character_sprites/pepper_wilde.png",
	&"michael_gumont.png": "res://assets/character_sprites/michael_gumont.png",
	&"mary_may.png": "res://assets/character_sprites/mary_may.png",
	&"constance_peterson.png": "res://assets/character_sprites/constance_peterson.png",
	&"randy_sommers.png": "res://assets/character_sprites/randy_sommers.png",
	&"medium.png": "res://assets/character_sprites/medium.png",
	&"novel_handler.tscn": "res://scenes/novel/novel_handler.tscn",
}


static func load_asset(file_name: StringName) -> Resource:
	if not _paths_by_file_name.has(file_name):
		push_error("AssetLibrary: unknown file_name %s" % file_name)
		return null
	var path: String = _paths_by_file_name[file_name]
	var loaded_resource: Resource = ResourceLoader.load(path)
	if loaded_resource == null:
		push_error("AssetLibrary: failed to load %s from %s" % [file_name, path])
		return null
	_ensure_dialogue_source_path(loaded_resource, path)
	return loaded_resource


## Dialogue Manager prefixes next_ids with ResourceUID.path_to_uid(resource_path).
## Remap loads can leave path on res://.godot/imported/*.tres (no UID), and a stale
## uid_cache can leave the source .dialogue without a runtime UID — both make every
## line advance call load("uid://…") with an invalid id.
static func _ensure_dialogue_source_path(resource: Resource, source_path: String) -> void:
	if not (resource is DialogueResource):
		return
	if resource.resource_path != source_path:
		resource.take_over_path(source_path)
	_ensure_dialogue_uid_registered(source_path)


static func _ensure_dialogue_uid_registered(source_path: String) -> void:
	var uid_str: String = ResourceUID.path_to_uid(source_path)
	if uid_str.begins_with("uid://"):
		return
	var import_uid: String = _read_import_uid(source_path)
	if import_uid.is_empty():
		push_warning("AssetLibrary: no UID for %s (reimport the .dialogue in Godot)" % source_path)
		return
	var id: int = ResourceUID.text_to_id(import_uid)
	if id == ResourceUID.INVALID_ID:
		push_warning("AssetLibrary: bad import UID %s for %s" % [import_uid, source_path])
		return
	if ResourceUID.has_id(id):
		ResourceUID.set_id(id, source_path)
	else:
		ResourceUID.add_id(id, source_path)


static func _read_import_uid(source_path: String) -> String:
	var import_path: String = "%s.import" % source_path
	if not FileAccess.file_exists(import_path):
		return ""
	var file: FileAccess = FileAccess.open(import_path, FileAccess.READ)
	if file == null:
		return ""
	while not file.eof_reached():
		var line: String = file.get_line().strip_edges()
		if line.begins_with("uid="):
			file.close()
			return line.trim_prefix("uid=").strip_edges().trim_prefix("\"").trim_suffix("\"")
	file.close()
	return ""
