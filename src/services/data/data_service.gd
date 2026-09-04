class_name DataService
extends IDataService

const SAVE_DIR = "user://saves"
const SAVE_PATH = "user://saves/save.json"
const SAVE_TEMP_PATH = "user://saves/save.json.temp"
const FILE_FORMAT: int = 1

var _factry := SaveDataFactory.new()
var _entries: Dictionary = {}

func _init() -> void:
	_load_file_into_entries()


func get_service_type() -> Enums.ServiceType:
	return Enums.ServiceType.DATA


func _load_file_into_entries() -> void:
	var data: Dictionary = _json_to_dict(SAVE_PATH)
	if data.get("format") == null || data.get("format") != FILE_FORMAT:
		push_error("this file format is not intended")
		return
	
	var entries := data.get("entries")
	if entries == null || typeof(entries) != TYPE_DICTIONARY:
		push_error("the file %s is not well formated", SAVE_PATH)
		return
	var dict_entries := entries as Dictionary
	for (key, value) in dict_entries:
		if typeof(entrie_value) != TYPE_DICTIONARY:
			push_error()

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
		push_error("loading data failed reason: %s", FileAccess.get_open_error())
		return {}
	
	var data := raw_data.get_as_text()
	raw_data.close()
	
	#then parse the Json as a String to a a Dicitonary
	var json = JSON.new()
	var error := json.parse(data)
	if error != OK:
		push_error("parsing failed error : %s lign : %s", [json.get_error_line(), json.get_error_line()])
		return {}
	var parsed_data = json.data
	#check type
	if typeof(parsed_data) != TYPE_DICTIONARY:
		push_error("parse to dictionary failed file: %s", path)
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
	
	if not _factry.has_type(save_type):
		push_error("save_type must be registered first")


func save() -> void:
	pass
