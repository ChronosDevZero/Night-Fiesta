class_name MainMenuPlan
extends RefCounted
## Asset map for SceneId.MAIN_MENU. Keys are AssetLibrary filenames.


static func asset_map() -> Dictionary:
	return {
		Enums.AssetType.BACKGROUND: [&"main_menu_bg.png"],
		Enums.AssetType.PACKED_SCENE: [&"main_menu_handler.tscn"],
		Enums.AssetType.BGM: [&"Night_Fiesta_Main_Theme_v3.mp3"],
		Enums.AssetType.SFX: [&"amb_title_void_hum.wav"],
	}
