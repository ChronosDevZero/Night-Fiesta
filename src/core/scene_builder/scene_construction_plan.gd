extends RefCounted
class_name SceneConstructionPlan

# SceneId → AssetType → Array of filename+extension (StringName).
# SceneResourceItem is built in plan_for — .new() cannot live in a const.
const _plans: Dictionary = {
	Enums.SceneId.LINE: {
		Enums.AssetType.BACKGROUND: [&"icon.svg"],
		Enums.AssetType.DIALOGUE: [&"smoke_balloon.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_orchestrator.tscn"],
	},
	Enums.SceneId.TENT: {
		Enums.AssetType.DIALOGUE: [&"smoke_balloon.dialogue"],
		Enums.AssetType.PACKED_SCENE: [&"novel_orchestrator.tscn"],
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
