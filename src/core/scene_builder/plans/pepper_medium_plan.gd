class_name PepperMediumPlan
extends RefCounted
## Asset map for SceneId.PEPPER_MEDIUM. Keys are AssetLibrary filenames.


static func asset_map() -> Dictionary:
	return {
		Enums.AssetType.BACKGROUND: [&"tent_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"medium.png", &"medium_sadface.png"],
		Enums.AssetType.DIALOGUE: [&"pepper_medium.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
		Enums.AssetType.BGM: [&"medium_v1.mp3"],
		Enums.AssetType.SFX: [
			&"sfx_tent_flap.wav",
			&"amb_tent_canvas_breathe_1.wav",
			&"amb_tent_canvas_breathe_2.wav",
			&"amb_tent_wood_settle_1.wav",
			&"sfx_talking_to_dead.wav",
		],
		Enums.AssetType.VOICE: [
			&"Medium(Pepper AhInsecurity).wav",
			&"Medium(Pepper YouShareHerDefect).wav",
			&"Medium(Pepper Trance).wav",
			&"Medium(Pepper IFeelTheFinePowder).wav",
			&"Medium(Pepper PromiseHer).wav",
			&"Pepper_Cia_Medium_1.wav",
			&"Pepper_Cia_Medium_2.wav"
		],
	}
