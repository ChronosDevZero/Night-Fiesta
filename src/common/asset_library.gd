extends RefCounted
class_name AssetLibrary

## Filename+extension → res:// path. Domain maps live under asset_maps/*.gd.

const _DIALOGUE_MAP: GDScript = preload("res://src/common/asset_maps/dialogue_asset_map.gd")
const _BACKGROUND_MAP: GDScript = preload("res://src/common/asset_maps/background_asset_map.gd")
const _SPRITE_MAP: GDScript = preload("res://src/common/asset_maps/sprite_asset_map.gd")
const _SCENE_MAP: GDScript = preload("res://src/common/asset_maps/scene_asset_map.gd")
const _OST_MAP: GDScript = preload("res://src/common/asset_maps/ost_asset_map.gd")
const _SFX_UI_MAP: GDScript = preload("res://src/common/asset_maps/sfx_ui_asset_map.gd")
const _SFX_STORY_MAP: GDScript = preload("res://src/common/asset_maps/sfx_story_asset_map.gd")
const _VO_MEDIUM_MAP: GDScript = preload("res://src/common/asset_maps/vo_medium_asset_map.gd")
const _VO_CIA_MAP: GDScript = preload("res://src/common/asset_maps/vo_cia_asset_map.gd")
const _VO_MARY_MAP: GDScript = preload("res://src/common/asset_maps/vo_mary_asset_map.gd")
const _VO_MICHAEL_MAP: GDScript = preload("res://src/common/asset_maps/vo_michael_asset_map.gd")
const _VO_PEPPER_MAP: GDScript = preload("res://src/common/asset_maps/vo_pepper_asset_map.gd")
const _VO_CONSTANCE_MAP: GDScript = preload("res://src/common/asset_maps/vo_constance_asset_map.gd")
const _VO_RANDY_MAP: GDScript = preload("res://src/common/asset_maps/vo_randy_asset_map.gd")

const _MAP_MODULES: Array[GDScript] = [
	_DIALOGUE_MAP,
	_BACKGROUND_MAP,
	_SPRITE_MAP,
	_SCENE_MAP,
	_OST_MAP,
	_SFX_UI_MAP,
	_SFX_STORY_MAP,
	_VO_MEDIUM_MAP,
	_VO_CIA_MAP,
	_VO_MARY_MAP,
	_VO_MICHAEL_MAP,
	_VO_PEPPER_MAP,
	_VO_CONSTANCE_MAP,
	_VO_RANDY_MAP,
]

static var _paths_by_file_name: Dictionary[StringName, String] = {}
static var _paths_ready: bool = false


static func _ensure_paths() -> void:
	if _paths_ready:
		return
	for plan_script: GDScript in _MAP_MODULES:
		var partial: Dictionary = plan_script.call("path_map") as Dictionary
		for key: Variant in partial:
			var file_name: StringName = key as StringName
			if _paths_by_file_name.has(file_name):
				push_error(
					"AssetLibrary: duplicate file_name %s (kept %s, ignored %s)"
					% [file_name, _paths_by_file_name[file_name], partial[key]]
				)
				continue
			_paths_by_file_name[file_name] = partial[key] as String
	_paths_ready = true


static func has_file(file_name: StringName) -> bool:
	_ensure_paths()
	return _paths_by_file_name.has(file_name)


static func path_for(file_name: StringName) -> String:
	_ensure_paths()
	if not _paths_by_file_name.has(file_name):
		push_error("AssetLibrary: unknown file_name %s" % file_name)
		return ""
	return _paths_by_file_name[file_name]


static func load_asset(file_name: StringName) -> Resource:
	var path: String = path_for(file_name)
	if path.is_empty():
		return null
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
