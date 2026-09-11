class_name DataService
extends IDataService

const SAVE_DIR: String = "user://saves"
const SAVE_PATH: String = SAVE_DIR + "/save.json"
const SAVE_TEMP_PATH: String = SAVE_DIR + "/save.json.temp"
const FILE_FORMAT: int = 1

var _factory := SaveDataFactory.new()
var _entries: Dictionary[String, SaveData] = {}


func _init() -> void:
	_load_file_into_entries()

func _load_file_into_entries() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var json_data: Dictionary = _json_to_dict(SAVE_PATH)
	if json_data.get("format") == null or json_data.get("format") != FILE_FORMAT:
		push_error("this file format is not intended or not created yet")
		return
	var entries: Variant = json_data.get("entries")
	if entries == null or entries is not Dictionary:
		push_error("the file %s is not well formatted" % SAVE_PATH)
		return
	var dict_entries: Dictionary = entries
	for save_id: String in dict_entries.keys():
		var entry: Variant = dict_entries.get(save_id)
		if entry is not Dictionary:
			push_error("the value of %s should be a dict" % save_id)
			continue
		var type_name: Variant = entry.get("type")
		var version: Variant = entry.get("version")
		var data: Variant = entry.get("data")
		if type_name is not String or version is not float or data is not Dictionary:
			push_error(
				"the value of \"%s\" should be typed dict(type: String, version: Int, data: dict)"
				% save_id
			)
			continue
		var save_type: Enums.DataType = DataTypeMap.string_to_enum(type_name)
		if save_type == Enums.DataType.NONE:
			continue
		var save_data: SaveData = _factory.create_from_file(
			save_type,
			save_id,
			int(version),
			data as Dictionary,
		)
		if save_data == null:
			continue
		_entries[save_id] = save_data

func _json_to_dict(path: String) -> Dictionary:
	var text: String = _get_str_from_file(path)
	var json := JSON.new()
	var error: Error = json.parse(text)
	if error != OK:
		push_error(
			"parsing failed error : %s line : %s"
			% [json.get_error_message(), json.get_error_line()]
		)
		return {}
	var parsed_data: Variant = json.data
	if parsed_data is not Dictionary:
		push_error("parse to dictionary failed file: %s" % path)
		return {}
	return parsed_data

func _get_str_from_file(path: String) -> String:
	var raw_data := FileAccess.open(path, FileAccess.READ)
	if raw_data == null:
		push_error("loading data failed reason: %s" % FileAccess.get_open_error())
		return ""
	var data: String = raw_data.get_as_text()
	raw_data.close()
	return data


func get_service_type() -> Enums.ServiceType:
	return Enums.ServiceType.DATA


func load_data(
	p_owner: Variant,
	save_type: Enums.DataType,
	save_id: String,
	version: int,
) -> void:
	if not is_instance_valid(p_owner):
		push_error("the owner is not valid")
		return
	if save_id.is_empty():
		push_error("save_id must not be empty")
		return
	var save_data: SaveData
	if _entries.has(save_id):
		save_data = _entries[save_id]
		if save_data.save_type != save_type:
			push_error("save_type mismatch")
			return
		if save_data.version != version:
			push_error("version mismatch")
			save_data = _factory.create(save_type, save_id, version)
			if save_data == null:
				return
			_entries[save_id] = save_data
	else:
		save_data = _factory.create(save_type, save_id, version)
		if save_data == null:
			return
		_entries[save_id] = save_data
	if is_instance_valid(save_data.owner) and not is_same(save_data.owner, p_owner):
		push_error("data belongs to another owner")
		return
	save_data.owner = p_owner
	save_data.copy_data()


func save() -> void:
	if not FileHelper.ensure_dir(SAVE_DIR):
		return
	var json_entries: Dictionary = {}
	for save_id: String in _entries:
		var current_save_data: SaveData = _entries[save_id]
		if current_save_data.owner != null and is_instance_valid(current_save_data.owner):
			current_save_data.set_data()
		json_entries[save_id] = {
			"type": DataTypeMap.enum_to_string(current_save_data.save_type),
			"version": current_save_data.version,
			"data": current_save_data.data,
		}
	var content: String = JSON.stringify({
		"format": FILE_FORMAT,
		"entries": json_entries,
	})
	var temp_file := FileAccess.open(SAVE_TEMP_PATH, FileAccess.WRITE)
	if temp_file == null:
		push_error("failed to open %s" % SAVE_TEMP_PATH)
		return
	if not temp_file.store_string(content):
		push_error("failed to write %s" % SAVE_TEMP_PATH)
		temp_file.close()
		return
	temp_file.close()
	FileHelper.replace_file(SAVE_PATH, SAVE_TEMP_PATH)
