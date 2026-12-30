extends RefCounted
class_name SaveDataFactory

# Static enum → SaveData script. Add a row when you add a DataType.
const _scripts_by_type: Dictionary[Enums.DataType, Script] = {
	Enums.DataType.GAME_STATE: preload("res://src/services/data/game_state_save_data.gd"),
	Enums.DataType.META: preload("res://src/services/data/meta_save_data.gd"),
	Enums.DataType.BOOKMARK: preload("res://src/services/data/bookmark_save_data.gd"),
	Enums.DataType.LOG: preload("res://src/services/data/log_save_data.gd"),
	Enums.DataType.SETTINGS: preload("res://src/services/data/settings_save_data.gd"),
}


func create(save_type: Enums.DataType, save_id: String, version: int) -> SaveData:
	if save_type == Enums.DataType.NONE or not has_type(save_type):
		push_error("save_type must be registered first")
		return null
	return _scripts_by_type.get(save_type).new(save_type, save_id, version) as SaveData

func has_type(save_type: Enums.DataType) -> bool:
	return save_type != Enums.DataType.NONE and _scripts_by_type.has(save_type)


func create_from_file(
	save_type: Enums.DataType,
	save_id: String,
	version: int,
	data: Dictionary,
) -> SaveData:
	var saved_data: SaveData = create(save_type, save_id, version)
	if saved_data == null:
		return null
	saved_data.data = data
	return saved_data
