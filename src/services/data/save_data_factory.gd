extends RefCounted
class_name SaveDataFactory

var _on_save: Dictionary[String, Script] = {}

func register_type(save_type: String, script: Script) -> void:
	if not save_type || not script:
		push_error("every field must not be empty")
		return
	
	if has_type(save_type):
		push_error("this save_type is already registered")
		return
	
	_on_save.set(save_type, script)

func create(save_type: String, save_id: String, version: int) -> SaveData:
	if not has_type(save_type):
		push_error("save_type must be register first")
		return null
	else:
		#_on_save.get(save_type).new() as SaveData
		return SaveData.new(save_type, save_id, version)

func create_from_file(
	save_type: String, 
	save_id: String, 
	version: int,
	data: Dictionary #for now i'll just guess that data are already serialized
) -> SaveData:
	#this already manage the not has_type case
	var saved_data: SaveData = create(save_type, save_id, version)
	if saved_data != null:
		saved_data._data = data #why not savec_data.set_data() here ?
	else:
		return null
	return saved_data

func has_type(save_type: String) -> bool:
	return _on_save.has(save_type)
