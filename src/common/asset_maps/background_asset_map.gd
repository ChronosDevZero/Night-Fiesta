class_name BackgroundAssetMap
extends RefCounted
## Background texture paths. Keys are AssetLibrary filenames.


static func path_map() -> Dictionary:
	return {
		&"line_bg.png": "res://assets/backgrounds/line_bg.png",
		&"line_bg_green.png": "res://assets/backgrounds/line_bg_green.png",
		&"line_bg_no_people.png": "res://assets/backgrounds/line_bg_no_people.png",
		&"tent_bg.png": "res://assets/backgrounds/tent_bg.png",
		&"main_menu_bg.png": "res://assets/backgrounds/main_menu_bg.png",
		&"tittle_bg.png": "res://assets/backgrounds/tittle_bg.png",
		&"sinner_ending_bg.png": "res://assets/backgrounds/sinner_ending_bg.png",
		&"escape_ending_bg.png": "res://assets/backgrounds/escape_ending_bg.png",
		&"apocalypse_ending_bg.png": "res://assets/backgrounds/apocalypse_ending_bg.png",
		&"sacrifice_ending_bg.png": "res://assets/backgrounds/sacrifice_ending_bg.png",
	}
