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
	&"constance_peterson.png": "res://assets/character_sprites/constance_peterson.png",
	&"randy_sommers.png": "res://assets/character_sprites/randy_sommers.png",
	&"medium.png": "res://assets/character_sprites/medium.png",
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
