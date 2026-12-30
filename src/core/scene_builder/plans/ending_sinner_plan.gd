class_name EndingSinnerPlan
extends RefCounted
## Asset map for SceneId.ENDING_SINNER. Keys are AssetLibrary filenames.


static func asset_map() -> Dictionary:
	return {
		Enums.AssetType.BACKGROUND: [&"sinner_ending_bg.png"],
		Enums.AssetType.DIALOGUE: [&"sinner_ending.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
		Enums.AssetType.BGM: [&"nf_bad_end_v2.mp3"],
		Enums.AssetType.SFX: [
			&"sfx_soul_contract_seal.wav",
		],
		Enums.AssetType.VOICE: [
			&"Medium(Sinner Ending_CiaMyOldFriend).wav",
			&"Medium(Sinner Ending_LooksLikeYouCameUpShort).wav",
			&"Medium(Sinner Ending_After12HundredYears).wav",
			&"Medium(Sinner Ending_NotEnoughTime).wav",
			&"Sinner_Cia_1.wav"
		],
	}
