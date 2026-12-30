class_name MaryMediumPlan
extends RefCounted
## Asset map for SceneId.MARY_MEDIUM. Keys are AssetLibrary filenames.


static func asset_map() -> Dictionary:
	return {
		Enums.AssetType.BACKGROUND: [&"tent_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"medium.png", &"medium_sadface.png"],
		Enums.AssetType.DIALOGUE: [&"mary_medium.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
		Enums.AssetType.BGM: [&"medium_v1.mp3"],
		Enums.AssetType.SFX: [
			&"sfx_tent_flap.wav",
			&"amb_tent_canvas_breathe_1.wav",
			&"amb_tent_canvas_breathe_2.wav",
			&"amb_tent_wood_settle_3.wav",
			&"sfx_talking_to_dead.wav",
			&"sfx_mary_mom_presence.wav",
		],
		Enums.AssetType.VOICE: [
			&"Medium(Mary_ShesClever).wav",
			&"Medium(Mary_SheSeemsVeryConfident).wav",
			&"Medium(Mary May_YouWoundMe).wav",
			&"Medium(Mary May_Trance).wav",
			&"Medium(Mary May SweetTaste).wav",
			&"Medium(Mary May YetStrange).wav",
			&"Cia_Medium_1.wav",
			&"Cia_Medium_2.wav",
			&"Cia_Medium_3.wav"
		],
	}
