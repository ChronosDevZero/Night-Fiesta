class_name SceneAssetMap
extends RefCounted
## Packed scene paths. Keys are AssetLibrary filenames.


static func path_map() -> Dictionary:
	return {
		&"novel_handler.tscn": "res://scenes/novel/novel_handler.tscn",
		&"main_menu_handler.tscn": "res://scenes/main_menu/main_menu_handler.tscn",
	}
