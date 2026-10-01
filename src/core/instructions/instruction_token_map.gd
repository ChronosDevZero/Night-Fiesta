extends RefCounted
class_name InstructionTokenMap

const _TRANSITION_TO_STR: Dictionary[int, String] = {
	Enums.TransitionId.NONE: "none",
	Enums.TransitionId.FADE_TO_BLACK: "fade_to_black",
	Enums.TransitionId.FADE_FROM_BLACK: "fade_from_black",
}

const _ACTOR_TRANSITION_TO_STR: Dictionary[int, String] = {
	Enums.ActorTransitionId.NONE: "none",
	Enums.ActorTransitionId.FADE_IN: "fade_in",
	Enums.ActorTransitionId.FADE_OUT: "fade_out",
	Enums.ActorTransitionId.EXPRESSION: "expression",
}

const _ACTOR_SLOT_TO_STR: Dictionary[int, String] = {
	Enums.ActorSlot.NONE: "none",
	Enums.ActorSlot.LEFT: "left",
	Enums.ActorSlot.RIGHT: "right",
	Enums.ActorSlot.CENTER: "center",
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

const _SOUND_KIND_TO_STR: Dictionary[int, String] = {
	Enums.SoundKind.NONE: "none",
	Enums.SoundKind.OST: "ost",
	Enums.SoundKind.SFX: "sfx",
	Enums.SoundKind.VO: "voice",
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


static func actor_transition_from_string(name: String) -> Enums.ActorTransitionId:
	var key: Variant = _ACTOR_TRANSITION_TO_STR.find_key(name)
	if key == null:
		return Enums.ActorTransitionId.NONE
	return key as Enums.ActorTransitionId


static func actor_transition_to_string(transition_id: Enums.ActorTransitionId) -> String:
	if not _ACTOR_TRANSITION_TO_STR.has(transition_id):
		return ""
	return _ACTOR_TRANSITION_TO_STR[transition_id]


static func actor_slot_from_string(name: String) -> Enums.ActorSlot:
	var key: Variant = _ACTOR_SLOT_TO_STR.find_key(name)
	if key == null:
		return Enums.ActorSlot.NONE
	return key as Enums.ActorSlot


static func actor_slot_to_string(slot: Enums.ActorSlot) -> String:
	if not _ACTOR_SLOT_TO_STR.has(slot):
		return ""
	return _ACTOR_SLOT_TO_STR[slot]


static func asset_type_from_string(name: String) -> Enums.AssetType:
	var key: Variant = _ASSET_TYPE_TO_STR.find_key(name)
	if key == null:
		return Enums.AssetType.NONE
	return key as Enums.AssetType


static func asset_type_to_string(asset_type: Enums.AssetType) -> String:
	if not _ASSET_TYPE_TO_STR.has(asset_type):
		return ""
	return _ASSET_TYPE_TO_STR[asset_type]


static func sound_kind_from_string(name: String) -> Enums.SoundKind:
	var key: Variant = _SOUND_KIND_TO_STR.find_key(name)
	if key == null:
		return Enums.SoundKind.NONE
	return key as Enums.SoundKind


static func sound_kind_to_string(kind: Enums.SoundKind) -> String:
	if not _SOUND_KIND_TO_STR.has(kind):
		return ""
	return _SOUND_KIND_TO_STR[kind]
