class_name IntroLinePlan
extends RefCounted
## Asset map for SceneId.INTRO_LINE. Keys are AssetLibrary filenames.


static func asset_map() -> Dictionary:
	return {
		Enums.AssetType.BACKGROUND: [&"line_bg_no_people.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"medium.png", &"medium_sadface.png"],
		Enums.AssetType.DIALOGUE: [&"intro.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
		Enums.AssetType.BGM: [&"ritualv1.mp3"],
		Enums.AssetType.SFX: [
			&"amb_line_night_wind.wav",
			&"sfx_year_card_1927.wav",
			&"sfx_owl_distant_1.wav",
			&"sfx_chains_appear.wav",
			&"sfx_soul_contract_seal.wav",
		],
		Enums.AssetType.VOICE: [
			&"Two years are up.wav",
			&"Cia you_ve always been my favorite.wav",
			&"You promised your soul.wav",
			&"Since when were you in a position to negotiate.wav",
			&"Oh_.wav",
			&"Oh hoho this is why.wav",
			&"Have some self-respect.wav",
			&"Get me two within the week.wav",
			&"And if you ever want to renew.wav",
			&"Opening Line_Cia_7.wav",
			&"Opening Line_Cia_8.wav",
			&"Opening Line_Cia_9.wav",
			&"Opening Line_Cia_10.wav",
			&"Opening Line_Cia_11.wav",
			&"Opening Line_Cia_12.wav",
			&"Opening Line_Cia_13.wav",
			&"Opening Line_Cia_14.wav"
		],
	}
