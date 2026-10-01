class_name MaryConcludePlan
extends RefCounted
## Asset map for SceneId.MARY_CONCLUDE. Keys are AssetLibrary filenames.


static func asset_map() -> Dictionary:
	return {
		Enums.AssetType.BACKGROUND: [&"line_bg_green.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"mary_may.png", &"mary_may_pount.png"],
		Enums.AssetType.DIALOGUE: [&"mary_conclude.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
		Enums.AssetType.BGM: [&"nf_dark_conversation_v1.mp3"],
		Enums.AssetType.SFX: [
			&"amb_line_night_wind.wav",
			&"amb_line_carnival_far_early_night.wav",
			&"sfx_tent_flap.wav",
			&"sfx_outcome_joined.wav",
			&"sfx_line_client_leave_footsteps.wav",
			&"sfx_outcome_left.wav",
			&"sfx_soul_contract_seal.wav",
			&"sfx_mary_left_relief.wav",
		],
		Enums.AssetType.VOICE: [
			&"Mary_Cia_conclude_4.wav",
			&"Mary_Cia_conclude_1.wav",
			&"Mary_Cia_conclude_5.wav",
			&"Mary_Cia_conclude_6.wav",
			&"Mary_Cia_conclude_7.wav",
			&"Mary_Cia_conclude_8.wav",
			&"Mary_Cia_conclude_9.wav",
			&"Mary_Cia_conclude_2.wav",
			&"Mary_Cia_conclude_3.wav",
			&"What_d She Say.wav",
			&"Nope I Figured You Out.wav",
			&"I Only Said I_d Give Up A Soul.wav",
			&"How Dumb Do You Think I Am.wav",
			&"While You Were Talking.wav",
			&"You Can Trade People For People.wav",
			&"Too Bad, Byeeee.wav",
			&"Fineee.wav",
			&"Momma Said No Deals With Devil.wav",
			&"That_s Super Nice Of You.wav",
			&"I Already Stole My Mom Back.wav",
			&"While You Were Talking I Figured It Out (Oil Sellers).wav",
			&"You_re Really Nice To Trade For My Mom.wav",
			&"If You Say So...wav"
		],
	}
