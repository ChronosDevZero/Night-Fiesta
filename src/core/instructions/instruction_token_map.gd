extends RefCounted
class_name InstructionTokenMap

const _TRANSITION_TO_STR: Dictionary[int, String] = {
	Enums.TransitionId.NONE: "none",
	Enums.TransitionId.FADE_TO_BLACK: "fade_to_black",
	Enums.TransitionId.FADE_FROM_BLACK: "fade_from_black",
}

const _ASSET_TYPE_TO_STR: Dictionary[int, String] = {
	Enums.AssetType.NONE: "none",
	Enums.AssetType.BACKGROUND: "background",
	Enums.AssetType.ACTOR_SPRITE: "actor_sprite",
	Enums.AssetType.BGM: "bgm",
	Enums.AssetType.SFX: "sfx",
	Enums.AssetType.DIALOGUE: "dialogue",
	Enums.AssetType.PACKED_SCENE: "packed_scene",
	Enums.AssetType.VOICE: "voice",
}


static func transition_from_string(name: String) -> Enums.TransitionId:
	var key: Variant = _TRANSITION_TO_STR.find_key(name)
	if key == null:
		return Enums.TransitionId.NONE
	return key as Enums.TransitionId


static func transition_to_string(transition_id: Enums.TransitionId) -> String:
	if not _TRANSITION_TO_STR.has(transition_id):
		return ""
	return _TRANSITION_TO_STR[transition_id]


static func asset_type_from_string(name: String) -> Enums.AssetType:
	var key: Variant = _ASSET_TYPE_TO_STR.find_key(name)
	if key == null:
		return Enums.AssetType.NONE
	return key as Enums.AssetType


static func asset_type_to_string(asset_type: Enums.AssetType) -> String:
	if not _ASSET_TYPE_TO_STR.has(asset_type):
		return ""
	return _ASSET_TYPE_TO_STR[asset_type]
