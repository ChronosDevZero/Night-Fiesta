class_name MichaelConcludePlan
extends RefCounted
## Asset map for SceneId.MICHAEL_CONCLUDE. Keys are AssetLibrary filenames.


static func asset_map() -> Dictionary:
	return {
		Enums.AssetType.BACKGROUND: [&"line_bg_green.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"michael_gumont.png", &"michael_gumont_sadface.png"],
		Enums.AssetType.DIALOGUE: [&"michael_conclude.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
		Enums.AssetType.BGM: [&"nf_dark_conversation_v1.mp3"],
		Enums.AssetType.SFX: [
			&"amb_line_night_wind.wav",
			&"amb_line_carnival_far_early_night.wav",
			&"sfx_tent_flap.wav",
			&"sfx_outcome_joined.wav",
			&"sfx_line_client_leave_footsteps.wav",
			&"sfx_outcome_left.wav",
			&"sfx_gun_raise_1911.wav",
		],
		Enums.AssetType.VOICE: [
			&"Michael_Cia_conclude_4.wav",
			&"Michael_Cia_conclude_5.wav",
			&"Michael_Cia_conclude_1.wav",
			&"Michael_Cia_conclude_2.wav",
			&"Michael_Cia_conclude_3.wav",
			&"michael american.wav",
			&"michael 1911.wav",
			&"michael did you.wav",
			&"michael i have.wav",
			&"michael looking.wav",
			&"michael thank you 1.wav",
			&"michael thank you 2.wav",
			&"michael left .wav"
		],
	}
