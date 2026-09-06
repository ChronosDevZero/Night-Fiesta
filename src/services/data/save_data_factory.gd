extends RefCounted
class_name SaveDataFactory

const _on_save: Dictionary[Enums.DataType, Script] = {
	Enums.DataType.GAME_STATE : preload("res://test/data/game_state.gd"), #remove me
	Enums.DataType.CLIENT : preload("res://test/data/client.gd"), #remove me
	}

func create(save_type: Enums.DataType, save_id: String, version: int) -> SaveData:
	if not has_type(save_type):
		push_error("save_type must be register first")
		return null
	else:
		return _on_save.get(save_type).new(save_type, save_id, version) as SaveData

func create_from_file(
	save_type: Enums.DataType, 
	save_id: String, 
	version: int,
	data: Dictionary #for now i'll just guess that data are already serialized
) -> SaveData:
	#this already manage the not has_type case
	var saved_data: SaveData = create(save_type, save_id, version)
	if saved_data == null:
		return null
	
	saved_data._data = data
	return saved_data

func has_type(save_type: Enums.DataType) -> bool:
	return _on_save.has(save_type)
