class_name DataTypeMap
extends RefCounted

const _ENUM_TO_STR: Dictionary[int, String] = {
	Enums.DataType.NONE: "none",
	Enums.DataType.GAME_STATE: "game_state",
	Enums.DataType.META: "meta",
	Enums.DataType.BOOKMARK: "bookmark",
	Enums.DataType.LOG: "log",
	Enums.DataType.SETTINGS: "settings",
}


static func enum_to_string(data_type: Enums.DataType) -> String:
	if not _ENUM_TO_STR.has(data_type):
		push_error("unknown DataType: %s" % data_type)
		return ""
	return _ENUM_TO_STR[data_type]


static func string_to_enum(type_name: String) -> Enums.DataType:
	var key: Variant = _ENUM_TO_STR.find_key(type_name)
	if key == null:
		push_error("unknown DataType name: %s" % type_name)
		return Enums.DataType.NONE
	return key as Enums.DataType
