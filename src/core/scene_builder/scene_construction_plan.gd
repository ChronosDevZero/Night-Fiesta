extends RefCounted
class_name SceneConstructionPlan

# SceneId → AssetType → Array of filename+extension (StringName).
# SceneResourceItem is built in plan_for — .new() cannot live in a const.
const _plans: Dictionary = {
	Enums.SceneId.INTRO: {
		Enums.AssetType.BACKGROUND: [&"tent_bg.png", &"line_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"medium.png"],
		Enums.AssetType.DIALOGUE: [&"intro.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
	},
	Enums.SceneId.PEPPER_INTAKE: {
		Enums.AssetType.BACKGROUND: [&"line_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"pepper_wilde.png"],
		Enums.AssetType.DIALOGUE: [&"pepper_intake.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
	},
	Enums.SceneId.PEPPER_MEDIUM: {
		Enums.AssetType.BACKGROUND: [&"tent_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"medium.png"],
		Enums.AssetType.DIALOGUE: [&"pepper_medium.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
	},
	Enums.SceneId.PEPPER_CONCLUDE: {
		Enums.AssetType.BACKGROUND: [&"line_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"pepper_wilde.png"],
		Enums.AssetType.DIALOGUE: [&"pepper_conclude.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
	},
	Enums.SceneId.MICHAEL_INTAKE: {
		Enums.AssetType.BACKGROUND: [&"line_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"michael_gumont.png"],
		Enums.AssetType.DIALOGUE: [&"michael_intake.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
	},
	Enums.SceneId.MICHAEL_MEDIUM: {
		Enums.AssetType.BACKGROUND: [&"tent_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"medium.png"],
		Enums.AssetType.DIALOGUE: [&"michael_medium.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
	},
	Enums.SceneId.MICHAEL_CONCLUDE: {
		Enums.AssetType.BACKGROUND: [&"line_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"michael_gumont.png"],
		Enums.AssetType.DIALOGUE: [&"michael_conclude.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
	},
	Enums.SceneId.MARY_INTAKE: {
		Enums.AssetType.BACKGROUND: [&"line_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"mary_may.png"],
		Enums.AssetType.DIALOGUE: [&"mary_intake.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
	},
	Enums.SceneId.MARY_MEDIUM: {
		Enums.AssetType.BACKGROUND: [&"tent_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"medium.png"],
		Enums.AssetType.DIALOGUE: [&"mary_medium.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
	},
	Enums.SceneId.MARY_CONCLUDE: {
		Enums.AssetType.BACKGROUND: [&"line_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"mary_may.png"],
		Enums.AssetType.DIALOGUE: [&"mary_conclude.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
	},
	Enums.SceneId.CONSTANCE_INTAKE: {
		Enums.AssetType.BACKGROUND: [&"line_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"constance_peterson.png"],
		Enums.AssetType.DIALOGUE: [&"constance_intake.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
	},
	Enums.SceneId.CONSTANCE_MEDIUM: {
		Enums.AssetType.BACKGROUND: [&"tent_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"medium.png"],
		Enums.AssetType.DIALOGUE: [&"constance_medium.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
	},
	Enums.SceneId.CONSTANCE_CONCLUDE: {
		Enums.AssetType.BACKGROUND: [&"line_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"constance_peterson.png"],
		Enums.AssetType.DIALOGUE: [&"constance_conclude.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
	},
	Enums.SceneId.RANDY_INTAKE: {
		Enums.AssetType.BACKGROUND: [&"line_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"randy_sommers.png"],
		Enums.AssetType.DIALOGUE: [&"randy_intake.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
	},
	Enums.SceneId.RANDY_MEDIUM: {
		Enums.AssetType.BACKGROUND: [&"tent_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"medium.png"],
		Enums.AssetType.DIALOGUE: [&"randy_medium.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
	},
	Enums.SceneId.RANDY_CONCLUDE: {
		Enums.AssetType.BACKGROUND: [&"line_bg.png"],
		Enums.AssetType.ACTOR_SPRITE: [&"randy_sommers.png"],
		Enums.AssetType.DIALOGUE: [&"randy_conclude.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_handler.tscn"],
	},
}


static func plan_for(scene_id: Enums.SceneId) -> Dictionary:
	if scene_id == Enums.SceneId.NONE or not _plans.has(scene_id):
		push_error("SceneConstructionPlan: unknown scene_id %s" % scene_id)
		return {}
	var authored: Dictionary = _plans[scene_id]
	var plan: Dictionary = {}
	for key: Variant in authored:
		var asset_type: Enums.AssetType = key as Enums.AssetType
		var file_names: Array = authored[key] as Array
		var items: Array[SceneResourceItem] = []
		for file_name_variant: Variant in file_names:
			var file_name: StringName = file_name_variant as StringName
			items.append(SceneResourceItem.new(file_name, asset_type))
		plan[asset_type] = items
	return plan
