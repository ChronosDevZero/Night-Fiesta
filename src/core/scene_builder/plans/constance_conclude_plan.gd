class_name ConstanceConcludePlan
extends RefCounted
## Asset map for SceneId.CONSTANCE_CONCLUDE. Keys are AssetLibrary filenames.


static func asset_map() -> Dictionary:
	return {
		Enums.AssetType.BACKGROUND: [&"line_bg_green.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"constance_peterson.png", &"constance_peterson_smile.png"],
		Enums.AssetType.DIALOGUE: [&"constance_conclude.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
		Enums.AssetType.BGM: [&"nf_dark_conversation_v1.mp3"],
		Enums.AssetType.SFX: [
			&"amb_line_night_wind.wav",
			&"amb_line_carnival_far_early_night.wav",
			&"sfx_tent_flap.wav",
			&"sfx_outcome_joined.wav",
			&"sfx_line_client_leave_footsteps.wav",
			&"sfx_outcome_left.wav",
		],
		Enums.AssetType.VOICE: [
			&"Constance_Cia_conclude_1.wav",
			&"Constance_Cia_conclude_2.wav",
			&"Constance_Cia_conclude_3.wav",
			&"1_Salvation at last.wav",
			&"2_You are cursed as well.wav",
			&"3_I understand thank you.wav",
			&"4_Your own curse.wav",
			&"5_I understand, my calling.wav",
			&"6_It seems this will be my greatest test yet.wav",
		],
	}
