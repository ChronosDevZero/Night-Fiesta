class_name RandyMediumPlan
extends RefCounted
## Asset map for SceneId.RANDY_MEDIUM. Keys are AssetLibrary filenames.


static func asset_map() -> Dictionary:
	return {
		Enums.AssetType.BACKGROUND: [&"tent_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"medium.png", &"medium_sadface.png"],
		Enums.AssetType.DIALOGUE: [&"randy_medium.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
		Enums.AssetType.BGM: [&"medium_v1.mp3"],
		Enums.AssetType.SFX: [
			&"sfx_tent_flap.wav",
			&"amb_tent_canvas_breathe_1.wav",
			&"amb_tent_canvas_breathe_3.wav",
			&"amb_tent_wood_settle_2.wav",
			&"sfx_talking_to_dead.wav",
		],
		Enums.AssetType.VOICE: [
			&"Medium(Randy SomethingAbout).wav",
			&"Medium(Randy WellWell).wav",
			&"Medium(Randy Trance).wav",
			&"Medium(Randy ISeeSmoke).wav",
			&"Medium(Randy INeedToTalk).wav",
			&"Cia_Randy_Medium_1.wav",
			&"Cia_Randy_Medium_2.wav",
			&"Cia_Randy_Medium_3.wav"
		],
	}
