class_name RandyConcludePlan
extends RefCounted
## Asset map for SceneId.RANDY_CONCLUDE. Keys are AssetLibrary filenames.


static func asset_map() -> Dictionary:
	return {
		Enums.AssetType.BACKGROUND: [&"line_bg_green.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"randy_sommers.png", &"randy_sommers_smile.png"],
		Enums.AssetType.DIALOGUE: [&"randy_conclude.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
		Enums.AssetType.BGM: [&"nf_dark_conversation_v1.mp3"],
		Enums.AssetType.SFX: [
			&"amb_line_night_wind.wav",
			&"amb_line_carnival_far_early_night.wav",
			&"sfx_tent_flap.wav",
			&"sfx_outcome_joined.wav",
			&"sfx_line_client_leave_footsteps.wav",
			&"sfx_outcome_left.wav",
			&"sfx_gun_holster.wav",
		],
		Enums.AssetType.VOICE: [
			&"Randy_Cia_conclude_1.wav",
			&"Randy_Cia_conclude_2.wav",
			&"Line 27.wav",
			&"Line 28.wav",
			&"Line 29.wav",
			&"Line 30.wav",
			&"Line 31.wav",
			&"Line 32.wav",
		],
	}
