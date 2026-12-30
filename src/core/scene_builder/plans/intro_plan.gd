class_name IntroPlan
extends RefCounted
## Asset map for SceneId.INTRO. Keys are AssetLibrary filenames.


static func asset_map() -> Dictionary:
	return {
		Enums.AssetType.BACKGROUND: [&"tent_bg.png", &"tittle_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [
			&"medium.png",
			&"medium_sadface.png",
			&"bullet_hole.png",
		],
		Enums.AssetType.DIALOGUE: [&"intro.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
		Enums.AssetType.BGM: [&"medium_v1.mp3"],
		Enums.AssetType.SFX: [
			&"amb_title_void_hum.wav",
			&"amb_tent_canvas_breathe_1.wav",
			&"amb_tent_wood_settle_1.wav",
			&"sfx_gunshoot.wav",
			&"sfx_tent_flap.wav",
			&"sfx_cliff_gravel_step.wav",
			&"sfx_spotlight_hit.wav",
			&"sfx_gun_raise_1911.wav",
			&"sfx_gun_holster.wav",
			&"sfx_soul_contract_seal.wav",
		],
		Enums.AssetType.VOICE: [
			&"I_ll bet you_d like a place to hide.wav",
			&"We take all types here.wav",
			&"Come work for me.wav",
			&"I was referring to your professionalism.wav",
			&"Good. Then this will be easy.wav",
			&"Work for me and I_ll keep you safe.wav",
			&"Oh and those medical supplies.wav",
			&"Steady work where you don_t ask questions.wav",
			&"Two years Cia.wav",
			&"Opening Line_Cia_1.wav",
			&"Opening Line_Cia_2.wav",
			&"Opening Line_Cia_3.wav",
			&"Opening Line_Cia_4.wav",
			&"Opening Line_Cia_5.wav",
			&"Opening Line_Cia_6.wav"
		],
	}
