extends RefCounted
class_name SceneBuildingItemsCatalogue

var backgrounds: Dictionary[StringName, SceneBuildingItem] = {}
var actor_sprites: Dictionary[StringName, SceneBuildingItem] = {}
var background_music: Dictionary[StringName, SceneBuildingItem] = {}
var sound_effects: Dictionary[StringName, SceneBuildingItem] = {}
var dialogues: Dictionary[StringName, SceneBuildingItem] = {}
var packed_scenes: Dictionary[StringName, SceneBuildingItem] = {}
var voice_lines: Dictionary[StringName, SceneBuildingItem] = {}


func bucket_for(asset_type: Enums.AssetType) -> Dictionary:
	match asset_type:
		Enums.AssetType.BACKGROUND:
			return backgrounds
		Enums.AssetType.ACTOR_SPRITE:
			return actor_sprites
		Enums.AssetType.BGM:
			return background_music
		Enums.AssetType.SFX:
			return sound_effects
		Enums.AssetType.DIALOGUE:
			return dialogues
		Enums.AssetType.PACKED_SCENE:
			return packed_scenes
		Enums.AssetType.VOICE:
			return voice_lines
		_:
			push_error("SceneBuildingItemsCatalogue: unknown AssetType %s" % asset_type)
			return {}


func get_item(asset_type: Enums.AssetType, resource_name: StringName) -> SceneBuildingItem:
	var bucket: Dictionary = bucket_for(asset_type)
	if not bucket.has(resource_name):
		return null
	return bucket[resource_name] as SceneBuildingItem


func wait_until_loaded(
	tree: SceneTree,
	asset_type: Enums.AssetType,
	resource_name: StringName,
	timeout_sec: float = 10.0,
	token: CancellationToken = null,
) -> bool:
	if tree == null:
		push_error("SceneBuildingItemsCatalogue.wait_until_loaded: tree is null")
		return false
	var item: SceneBuildingItem = get_item(asset_type, resource_name)
	if item == null:
		push_error(
			"SceneBuildingItemsCatalogue.wait_until_loaded: %s not in catalogue for type %s"
			% [resource_name, asset_type]
		)
		return false
	var deadline: float = Time.get_ticks_msec() / 1000.0 + timeout_sec
	while Time.get_ticks_msec() / 1000.0 < deadline:
		if token != null and token.is_cancellation_requested():
			return false
		if item.loaded and item.resource != null:
			return true
		await tree.process_frame
	push_error(
		"SceneBuildingItemsCatalogue.wait_until_loaded: timeout waiting for %s (%s)"
		% [resource_name, asset_type]
	)
	return false
