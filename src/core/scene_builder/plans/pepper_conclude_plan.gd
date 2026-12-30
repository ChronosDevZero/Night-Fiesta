class_name PepperConcludePlan
extends RefCounted
## Asset map for SceneId.PEPPER_CONCLUDE. Keys are AssetLibrary filenames.


static func asset_map() -> Dictionary:
	return {
		Enums.AssetType.BACKGROUND: [&"line_bg_green.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"pepper_wilde.png", &"pepper_wilde_serious.png"],
		Enums.AssetType.DIALOGUE: [&"pepper_conclude.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
		Enums.AssetType.BGM: [&"nf_dark_conversation_v1.mp3"],
		Enums.AssetType.SFX: [
			&"amb_line_night_wind.wav",
			&"amb_line_carnival_far_early_dawn.wav",
			&"sfx_tent_flap.wav",
			&"sfx_outcome_joined.wav",
			&"sfx_line_client_leave_footsteps.wav",
			&"sfx_outcome_left.wav",
			&"sfx_writing_pen.wav",
		],
		Enums.AssetType.VOICE: [
			&"Pepper_Cia_conclude_1.wav",
			&"Pepper_Cia_conclude_4.wav",
			&"Pepper_Cia_conclude_2.wav",
			&"Pepper_Cia_conclude_5.wav",
			&"Pepper_Cia_conclude_3.wav",
			&"PepperConcludingR1.wav",
			&"PepperConcludingR2.wav",
			&"PepperConcludingR3.wav",
			&"PepperConcludingR4.wav",
			&"PepperConcludingR5.wav",
			&"PepperConcludingR6.wav",
			&"PepperConcludingR7.wav",
			&"PepperConcludingR8.wav",
			&"PepperConcludingR9.wav",
			&"PepperConcludingR10.wav"
		],
	}
