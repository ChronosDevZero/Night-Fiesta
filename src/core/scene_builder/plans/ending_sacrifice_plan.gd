class_name EndingSacrificePlan
extends RefCounted
## Asset map for SceneId.ENDING_SACRIFICE. Keys are AssetLibrary filenames.


static func asset_map() -> Dictionary:
	return {
		Enums.AssetType.BACKGROUND: [&"sacrifice_ending_bg.png"],
		Enums.AssetType.DIALOGUE: [&"sacrifice_ending.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
		Enums.AssetType.BGM: [&"ritualv1.mp3"],
		Enums.AssetType.SFX: [
			&"amb_line_night_wind.wav",
			&"sfx_chains_appear.wav",
		],
		Enums.AssetType.VOICE: [
			&"Sacrifice_Cia_1.wav",
			&"Sacrifice_Cia_2.wav",
			&"Sacrifice_Cia_3.wav",
			&"Sacrifice_Cia_4.wav"
		],
	}
