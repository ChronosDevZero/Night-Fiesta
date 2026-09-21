extends RefCounted
class_name AssetLibrary

# Unique filename+extension → res:// path. Add a row when you add a file.
const _paths_by_file_name: Dictionary[StringName, String] = {
	&"icon.svg": "res://icon.svg",
	&"smoke_balloon.dialogue": "res://dialogue/smoke_balloon.dialogue",
	&"novel_orchestrator.tscn": "res://scenes/novel/novel_orchestrator.tscn",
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
	return loaded_resource
