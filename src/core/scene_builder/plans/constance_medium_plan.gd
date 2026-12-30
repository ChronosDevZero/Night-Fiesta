class_name ConstanceMediumPlan
extends RefCounted
## Asset map for SceneId.CONSTANCE_MEDIUM. Keys are AssetLibrary filenames.


static func asset_map() -> Dictionary:
	return {
		Enums.AssetType.BACKGROUND: [&"tent_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"medium.png", &"medium_sadface.png"],
		Enums.AssetType.DIALOGUE: [&"constance_medium.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
		Enums.AssetType.BGM: [&"medium_v1.mp3"],
		Enums.AssetType.SFX: [
			&"sfx_tent_flap.wav",
			&"amb_tent_canvas_breathe_1.wav",
			&"amb_tent_canvas_breathe_2.wav",
			&"amb_tent_wood_settle_2.wav",
			&"sfx_talking_to_dead.wav",
			&"sfx_constance_curse_presence.wav",
		],
		Enums.AssetType.VOICE: [
			&"Medium(Constance ADifficultSoul).wav",
			&"Medium(Constance YouAlwaysHadCharm).wav",
			&"Medium(Constance Trance).wav",
			&"Medium(Constance TheAirClatters).wav",
			&"Medium(Constance SheWantsToBelieve).wav",
			&"Constance_Cia_Medium_1.wav",
			&"Constance_Cia_Medium_2.wav"
		],
	}
