class_name EndingEscapePlan
extends RefCounted
## Asset map for SceneId.ENDING_ESCAPE. Keys are AssetLibrary filenames.


static func asset_map() -> Dictionary:
	return {
		Enums.AssetType.BACKGROUND: [&"escape_ending_bg.png"],
		Enums.AssetType.DIALOGUE: [&"escape_ending.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
		Enums.AssetType.BGM: [&"nf_neutral_end.mp3"],
		Enums.AssetType.VOICE: [
			&"Escape_Cia_1.wav",
			&"Escape_Cia_2.wav",
			&"Escape_Cia_3.wav",
			&"Escape_Cia_4.wav"
		],
	}
