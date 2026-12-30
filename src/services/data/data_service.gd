class_name DataService
extends IDataService

const SAVE_DIR: String = "user://saves"
const SAVE_PATH: String = SAVE_DIR + "/save.json"
const SAVE_TEMP_PATH: String = SAVE_DIR + "/save.json.temp"
const SAVE_BACK_PATH: String = SAVE_DIR + "/save.back"
const FILE_FORMAT: int = 1

var _factory := SaveDataFactory.new()
var _entries: Dictionary[String, SaveData] = {}


func _init() -> void:
	_load_file_into_entries()


func _load_file_into_entries() -> void:
	if _try_load_path(SAVE_PATH):
		return
	if _try_load_path(SAVE_BACK_PATH):
		return


## Returns true if the path was missing (empty start) or loaded successfully.
## Returns false if the path exists but is corrupt / unusable (caller may try backup).
func _try_load_path(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var json_data: Dictionary = _json_to_dict(path)
	if json_data.is_empty():
		push_error("DataService: unusable save at %s" % path)
		return false
	if json_data.get("format") == null or json_data.get("format") != FILE_FORMAT:
		push_error("this file format is not intended or not created yet (%s)" % path)
		return false
	var entries: Variant = json_data.get("entries")
	if entries == null or entries is not Dictionary:
		push_error("the file %s is not well formatted" % path)
		return false
	_entries.clear()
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
	return true

func _json_to_dict(path: String) -> Dictionary:
	var text: String = _get_str_from_file(path)
	if text.is_empty():
		return {}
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
	var envelope: Dictionary = build_save_envelope()
	write_save_envelope(envelope)


## Pack owners on the calling thread (main). Deep-copies entry data for a worker.
func build_save_envelope() -> Dictionary:
	var json_entries: Dictionary = {}
	for save_id: String in _entries:
		var current_save_data: SaveData = _entries[save_id]
		if current_save_data.owner != null and is_instance_valid(current_save_data.owner):
			current_save_data.set_data()
		var packed_data: Dictionary = current_save_data.data.duplicate(true)
		json_entries[save_id] = {
			"type": DataTypeMap.enum_to_string(current_save_data.save_type),
			"version": current_save_data.version,
			"data": packed_data,
		}
	return {
		"format": FILE_FORMAT,
		"entries": json_entries,
	}


## Write a packed envelope. Safe for a BackgroundTask worker (JSON + FileAccess only).
## Returns false if cancelled or I/O failed.
func write_save_envelope(
	envelope: Dictionary,
	token: CancellationToken = null,
) -> bool:
	if _is_save_cancelled(token):
		return false
	if not FileHelper.ensure_dir(SAVE_DIR):
		return false
	if _is_save_cancelled(token):
		return false
	var content: String = JSON.stringify(envelope)
	var temp_file := FileAccess.open(SAVE_TEMP_PATH, FileAccess.WRITE)
	if temp_file == null:
		push_error("failed to open %s" % SAVE_TEMP_PATH)
		return false
	if not temp_file.store_string(content):
		push_error("failed to write %s" % SAVE_TEMP_PATH)
		temp_file.close()
		return false
	temp_file.close()
	if _is_save_cancelled(token):
		_remove_temp_save()
		return false
	return FileHelper.promote_temp_with_backup(SAVE_PATH, SAVE_TEMP_PATH, SAVE_BACK_PATH)


func _is_save_cancelled(token: CancellationToken) -> bool:
	return token != null and token.is_cancellation_requested()


func _remove_temp_save() -> void:
	if not FileAccess.file_exists(SAVE_TEMP_PATH):
		return
	var remove_error: Error = DirAccess.remove_absolute(SAVE_TEMP_PATH)
	if remove_error != OK:
		push_error("failed to remove cancelled temp %s" % SAVE_TEMP_PATH)
