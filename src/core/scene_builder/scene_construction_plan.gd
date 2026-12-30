extends RefCounted
class_name SceneConstructionPlan

## SceneId → plan module under plans/*.gd. Keys in each map are AssetLibrary filenames.
## SceneResourceItem is built in plan_for — .new() cannot live in a const.

const _MAIN_MENU_PLAN: GDScript = preload("res://src/core/scene_builder/plans/main_menu_plan.gd")
const _INTRO_PLAN: GDScript = preload("res://src/core/scene_builder/plans/intro_plan.gd")
const _INTRO_LINE_PLAN: GDScript = preload("res://src/core/scene_builder/plans/intro_line_plan.gd")
const _PEPPER_INTAKE_PLAN: GDScript = preload("res://src/core/scene_builder/plans/pepper_intake_plan.gd")
const _PEPPER_MEDIUM_PLAN: GDScript = preload("res://src/core/scene_builder/plans/pepper_medium_plan.gd")
const _PEPPER_CONCLUDE_PLAN: GDScript = preload("res://src/core/scene_builder/plans/pepper_conclude_plan.gd")
const _MICHAEL_INTAKE_PLAN: GDScript = preload("res://src/core/scene_builder/plans/michael_intake_plan.gd")
const _MICHAEL_MEDIUM_PLAN: GDScript = preload("res://src/core/scene_builder/plans/michael_medium_plan.gd")
const _MICHAEL_CONCLUDE_PLAN: GDScript = preload("res://src/core/scene_builder/plans/michael_conclude_plan.gd")
const _MARY_INTAKE_PLAN: GDScript = preload("res://src/core/scene_builder/plans/mary_intake_plan.gd")
const _MARY_MEDIUM_PLAN: GDScript = preload("res://src/core/scene_builder/plans/mary_medium_plan.gd")
const _MARY_CONCLUDE_PLAN: GDScript = preload("res://src/core/scene_builder/plans/mary_conclude_plan.gd")
const _CONSTANCE_INTAKE_PLAN: GDScript = preload("res://src/core/scene_builder/plans/constance_intake_plan.gd")
const _CONSTANCE_MEDIUM_PLAN: GDScript = preload("res://src/core/scene_builder/plans/constance_medium_plan.gd")
const _CONSTANCE_CONCLUDE_PLAN: GDScript = preload("res://src/core/scene_builder/plans/constance_conclude_plan.gd")
const _RANDY_INTAKE_PLAN: GDScript = preload("res://src/core/scene_builder/plans/randy_intake_plan.gd")
const _RANDY_MEDIUM_PLAN: GDScript = preload("res://src/core/scene_builder/plans/randy_medium_plan.gd")
const _RANDY_CONCLUDE_PLAN: GDScript = preload("res://src/core/scene_builder/plans/randy_conclude_plan.gd")
const _ENDING_SACRIFICE_PLAN: GDScript = preload("res://src/core/scene_builder/plans/ending_sacrifice_plan.gd")
const _ENDING_SINNER_PLAN: GDScript = preload("res://src/core/scene_builder/plans/ending_sinner_plan.gd")
const _ENDING_ESCAPE_PLAN: GDScript = preload("res://src/core/scene_builder/plans/ending_escape_plan.gd")
const _ENDING_APOCALYPSE_PLAN: GDScript = preload("res://src/core/scene_builder/plans/ending_apocalypse_plan.gd")

const _PLAN_MODULES: Dictionary = {
	Enums.SceneId.MAIN_MENU: _MAIN_MENU_PLAN,
	Enums.SceneId.INTRO: _INTRO_PLAN,
	Enums.SceneId.INTRO_LINE: _INTRO_LINE_PLAN,
	Enums.SceneId.PEPPER_INTAKE: _PEPPER_INTAKE_PLAN,
	Enums.SceneId.PEPPER_MEDIUM: _PEPPER_MEDIUM_PLAN,
	Enums.SceneId.PEPPER_CONCLUDE: _PEPPER_CONCLUDE_PLAN,
	Enums.SceneId.MICHAEL_INTAKE: _MICHAEL_INTAKE_PLAN,
	Enums.SceneId.MICHAEL_MEDIUM: _MICHAEL_MEDIUM_PLAN,
	Enums.SceneId.MICHAEL_CONCLUDE: _MICHAEL_CONCLUDE_PLAN,
	Enums.SceneId.MARY_INTAKE: _MARY_INTAKE_PLAN,
	Enums.SceneId.MARY_MEDIUM: _MARY_MEDIUM_PLAN,
	Enums.SceneId.MARY_CONCLUDE: _MARY_CONCLUDE_PLAN,
	Enums.SceneId.CONSTANCE_INTAKE: _CONSTANCE_INTAKE_PLAN,
	Enums.SceneId.CONSTANCE_MEDIUM: _CONSTANCE_MEDIUM_PLAN,
	Enums.SceneId.CONSTANCE_CONCLUDE: _CONSTANCE_CONCLUDE_PLAN,
	Enums.SceneId.RANDY_INTAKE: _RANDY_INTAKE_PLAN,
	Enums.SceneId.RANDY_MEDIUM: _RANDY_MEDIUM_PLAN,
	Enums.SceneId.RANDY_CONCLUDE: _RANDY_CONCLUDE_PLAN,
	Enums.SceneId.ENDING_SACRIFICE: _ENDING_SACRIFICE_PLAN,
	Enums.SceneId.ENDING_SINNER: _ENDING_SINNER_PLAN,
	Enums.SceneId.ENDING_ESCAPE: _ENDING_ESCAPE_PLAN,
	Enums.SceneId.ENDING_APOCALYPSE: _ENDING_APOCALYPSE_PLAN,
}


static func plan_for(scene_id: Enums.SceneId) -> Dictionary:
	if scene_id == Enums.SceneId.NONE:
		push_error("SceneConstructionPlan: unknown scene_id %s" % scene_id)
		return {}
	if not _PLAN_MODULES.has(scene_id):
		push_error("SceneConstructionPlan: unknown scene_id %s" % scene_id)
		return {}
	return _build_items(_authored_map_for(scene_id))


static func _authored_map_for(scene_id: Enums.SceneId) -> Dictionary:
	var plan_script: GDScript = _PLAN_MODULES[scene_id] as GDScript
	if plan_script == null:
		push_error("SceneConstructionPlan: null plan module for %s" % scene_id)
		return {}
	return plan_script.call("asset_map") as Dictionary


static func _build_items(authored: Dictionary) -> Dictionary:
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
