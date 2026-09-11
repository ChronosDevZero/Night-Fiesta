class_name DataService
extends IDataService

const SAVE_DIR = "user://saves"
const SAVE_PATH = SAVE_DIR + "/save.json"
const SAVE_TEMP_PATH = SAVE_DIR + "/save.json.temp"
const FILE_FORMAT: int = 1
const ENUM_TO_STR: Dictionary = {
	Enums.DataType.GAME_STATE : "game_state",
	Enums.DataType.CLIENT : "client",
}

var _factory := SaveDataFactory.new()
#this dict map save_id to it's save data
var _entries: Dictionary[String, SaveData] = {}


func _init() -> void:
	_load_file_into_entries(SAVE_PATH)


func get_service_type() -> Enums.ServiceType:
	return Enums.ServiceType.DATA


func _load_file_into_entries(path: String) -> void:
	var json_data: Dictionary = _json_to_dict(path)
	if json_data.get("format") == null || json_data.get("format") != FILE_FORMAT:
		push_error("this file format is not intended or not created yet")
		return
	
	var entries = json_data.get("entries")
	if entries == null || entries is not Dictionary:
		push_error("the file %s is not well formated" % path)
		return
	
	# made a new var with the right type so i can call method or should i just call the fonction on entries ????
	var dict_entries := entries as Dictionary
	
	# now we check every entrie and make sure i's well formated before updateing the _entries
	for save_id in dict_entries.keys():
		var entrie = dict_entries.get(save_id)
		#check type of entries value
		if entrie is not Dictionary:
			push_error("the value of %s sould be a dict" % save_id)
			continue
		
		var type = entrie.get("type")
		var version = entrie.get("version")
		var data = entrie.get("data")
		#check type inside entries value
		if (type is not String || version is not float || data is not Dictionary):
			push_error("the value of \"%s\" sould be typed dict(type: String, version: Int, data: dict)" % save_id)
			continue
		
		var save_data := _factory.create_from_file(ENUM_TO_STR.find_key(type), save_id, version, data)
		if save_data == null:
			continue
		else:
			_entries[save_id] = save_data

#added this helper for clarity
func _json_to_dict(path: String) -> Dictionary:
	# check if the path is available
	var data: String = _get_str_from_file(path)
	
	#then parse the Json as a String to a a Dicitonary
	var json = JSON.new()
	var error := json.parse(data)
	if error != OK:
		push_error("parsing failed error : %s lign : %s" % [json.get_error_message(), json.get_error_line()])
		return {}
	var parsed_data = json.data
	#check type
	if parsed_data is not Dictionary:
		push_error("parse to dictionary failed file: %s" % path)
		return {}
	
	return parsed_data

func _get_str_from_file(path:String) -> String:
	if not _file_available(path):
		return ""
	
	#open and read
	var raw_data := FileAccess.open(path, FileAccess.READ)
	if raw_data == null:
		push_error("loading data failed reason: %s" % FileAccess.get_open_error())
		return ""
	
	var data := raw_data.get_as_text()
	raw_data.close()
	
	return data

func _file_available(path:String) -> bool:
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		var make_dir_error: Error = DirAccess.make_dir_recursive_absolute(SAVE_DIR)
		if make_dir_error != OK:
			push_error("failed create %s" % path)
			return false
	if not FileAccess.file_exists(path):
		var save_file := FileAccess.open(path, FileAccess.WRITE)
		if not save_file.store_string(""):
			push_error("failed to write %s" % path)
			return false
		save_file.close()
	return true

func load_data(
	p_owner: Variant,
	save_type: Enums.DataType,
	save_id: String,
	version: int
) -> void:
	if p_owner == null || not is_instance_valid(p_owner) :
		push_error("the owner is not valid")
		return
	
	if save_type == null || save_id == null:
		push_error("save_type and save_id field must not be empty")
		return
	
	if not _factory.has_type(save_type):
		push_error("script for save_type is not registered in the factory")
		return
	
	if _entries.has(save_id):
		# hit
		var blob: SaveData = _entries.get(save_id)
		if save_type != blob._save_type:
			push_error("save_type missmatch")
			_entries[save_id] = _factory.create(save_type, save_id, version) 
	else:
		#miss
		var blob: SaveData = _factory.create(save_type, save_id, version)
		if blob == null:
			push_error("faild to create save data")
			return
		else:
			_entries[save_id] = blob
	
	var save_data: SaveData = _entries[save_id]
	if not is_same(save_data._owner, p_owner):
		push_error("data belong to another owner")
		return
	
	save_data._owner = p_owner
	save_data.copy_data()


func save() -> void:
	_file_available(SAVE_TEMP_PATH)
	var json_formated_entrie: Dictionary
	
	for save_id in _entries.keys():
		var current_save_data: SaveData = _entries.get(save_id)
		current_save_data.set_data()
		
		json_formated_entrie[save_id] = {
			#this cast an enum to a string eponym
			"type": ENUM_TO_STR[current_save_data._save_type],
			"version": current_save_data.get("version"),
			#this dict should have been serialized by set_data
			"data": current_save_data.get("data")
		}
	
	var content := JSON.stringify({"format" : FILE_FORMAT, "entries" : json_formated_entrie})
	
	var temp_file := FileAccess.open(SAVE_TEMP_PATH, FileAccess.WRITE)
	if temp_file == null:
		push_error("failed to open %s" % SAVE_TEMP_PATH)
		return
	if not temp_file.store_string(content):
		push_error("failed to write %s" % SAVE_TEMP_PATH)
		return
	temp_file.close()
	
	#this should overwrite the save_file if it existe
	if DirAccess.dir_exists_absolute(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
	var save_rename_error := DirAccess.rename_absolute(SAVE_TEMP_PATH, SAVE_PATH)
	if save_rename_error != OK:
		push_error("failed to rename %s to %s" % [SAVE_TEMP_PATH, SAVE_PATH])
	return
