class_name DataService
extends IDataService

const SAVE_DIR = "user://saves"
const SAVE_PATH = "user://saves/save.json"
const SAVE_TEMP_PATH = "user://saves/save.json.temp"
const FILE_FORMAT: int = 1

var _factory := SaveDataFactory.new()
var _entries: Dictionary = {}

func _init() -> void:
	_load_file_into_entries()


func get_service_type() -> Enums.ServiceType:
	return Enums.ServiceType.DATA


func _load_file_into_entries() -> void:
	var json_data: Dictionary = _json_to_dict(SAVE_PATH)
	if json_data.get("format") == null || json_data.get("format") != FILE_FORMAT:
		push_error("this file format is not intended or not created yet")
		return
	
	var entries = json_data.get("entries")
	if entries == null || typeof(entries) != TYPE_DICTIONARY:
		push_error("the file %s is not well formated" % SAVE_PATH)
		return
	
	# made a new var with the right type so i can call method or should i just call the fonction on entries ????
	var dict_entries := entries as Dictionary
	
	# now we check every entrie and make sure i's well formated before updateing the _entries
	for save_id in dict_entries.keys():
		var entrie = dict_entries.get(save_id)
		#check type of entries value
		if typeof(entrie) != TYPE_DICTIONARY:
			push_error("the value of %s sould be a dict" % save_id)
			continue
		
		var save_type = entrie.get("save_type")
		var version = entrie.get("version")
		var data = entrie.get("data")
		#check type inside entries value
		if (
		typeof(save_type) != TYPE_STRING ||
		typeof(version) != TYPE_INT ||
		typeof(data) != TYPE_DICTIONARY):
			push_error("the value of %s sould be a dict(type: String, version: Int, data: dict)" % save_id)
			continue
		
		var save_data := _factory.create_from_file(save_type, save_id, version, data)
		if save_data == null:
			continue
		else:
			_entries[save_id] = save_data

#added this helper for clarity
func _json_to_dict(path: String) -> Dictionary:
	# check if the path iss available
	if not FileAccess.file_exists(SAVE_PATH):
		# not sure if i should push an error here since this behavior is expected
		# push_error("the targetted file doesn't exist")
		return {}
	
	#open and read
	var raw_data := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if raw_data == null:
		push_error("loading data failed reason: %s" % FileAccess.get_open_error())
		return {}
	
	var data := raw_data.get_as_text()
	raw_data.close()
	
	#then parse the Json as a String to a a Dicitonary
	var json = JSON.new()
	var error := json.parse(data)
	if error != OK:
		push_error("parsing failed error : %s lign : %s" % [json.get_error_line(), json.get_error_line()])
		return {}
	var parsed_data = json.data
	#check type
	if typeof(parsed_data) != TYPE_DICTIONARY:
		push_error("parse to dictionary failed file: %s" % path)
		return {}
	
	return parsed_data

func load_data(
	p_owner: Variant,
	save_type: String,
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
		push_error("save_type must be registered first")
	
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
	if not is_same(save_data, p_owner):
		push_error("data belong to another owner")
		return
	
	save_data._owner = p_owner
	save_data.copy_data()


func save() -> void:
	var make_dir_error: Error = DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	if make_dir_error != OK:
		push_error("failed create path reason: %s" % DirAccess.get_open_error())
		return
	
	for save_data: SaveData in _entries.values():
		if is_instance_valid(save_data._owner):
			save_data.set_data()
	
	var content := JSON.stringify({"format" : 1, "entries" : _entries})
	
	var temp_file := FileAccess.open(SAVE_TEMP_PATH, FileAccess.WRITE)
	if not temp_file.store_string(content):
		push_error("failed to write %s" % SAVE_TEMP_PATH)
	temp_file.close()
	
	#this should overwrite the save_file if it existe
	var save_rename_error := DirAccess.rename_absolute(SAVE_TEMP_PATH, SAVE_PATH)
	if save_rename_error != OK:
		push_error("failed to rename %s to %s" % [SAVE_TEMP_PATH, SAVE_PATH])
	
	return
