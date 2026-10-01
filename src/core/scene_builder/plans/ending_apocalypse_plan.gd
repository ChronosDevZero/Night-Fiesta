class_name EndingApocalypsePlan
extends RefCounted
## Asset map for SceneId.ENDING_APOCALYPSE. Keys are AssetLibrary filenames.


static func asset_map() -> Dictionary:
	return {
		Enums.AssetType.BACKGROUND: [&"apocalypse_ending_bg.png"],
		Enums.AssetType.DIALOGUE: [&"apocalypse_ending.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
		Enums.AssetType.BGM: [&"nf_bad_end_v2.mp3"],
		Enums.AssetType.SFX: [
			&"sfx_owl_distant_2.wav",
		],
		Enums.AssetType.VOICE: [
			&"Apocalypse_Cia_1.wav",
			&"Apocalypse_Cia_2.wav",
			&"Apocalypse_Cia_3.wav"
		],
	}
