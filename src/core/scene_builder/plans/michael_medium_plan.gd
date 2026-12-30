class_name MichaelMediumPlan
extends RefCounted
## Asset map for SceneId.MICHAEL_MEDIUM. Keys are AssetLibrary filenames.


static func asset_map() -> Dictionary:
	return {
		Enums.AssetType.BACKGROUND: [&"tent_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"medium.png", &"medium_sadface.png"],
		Enums.AssetType.DIALOGUE: [&"michael_medium.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
		Enums.AssetType.BGM: [&"medium_v1.mp3"],
		Enums.AssetType.SFX: [
			&"sfx_tent_flap.wav",
			&"amb_tent_canvas_breathe_1.wav",
			&"amb_tent_canvas_breathe_3.wav",
			&"amb_tent_wood_settle_1.wav",
			&"sfx_talking_to_dead.wav",
			&"sfx_michael_already_dead_drone.wav",
			&"sfx_michael_somme_distant.wav",
		],
		Enums.AssetType.VOICE: [
			&"Medium(Michael ThisOneIsDead).wav",
			&"Medium(Michael ABrokenSoul).wav",
			&"Medium(Michael WeTakeWhatWeCan).wav",
			&"Medium(Michael Trance).wav",
			&"Medium(Michael ISmellAThickHaze).wav",
			&"Medium(Michael HeIsAlreadyDead).wav",
			&"Michael_Cia_Medium_1.wav"
		],
	}
